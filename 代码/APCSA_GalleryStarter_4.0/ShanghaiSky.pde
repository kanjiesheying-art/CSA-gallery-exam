// All times, including the dates on the weather response, are Shanghai civil time.
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;

class ShanghaiWeather {
  final LocalDateTime observed, sunrise, sunset;
  final int code, temperature;
  final float cover, wet, snow, fog, windX, windZ;

  ShanghaiWeather(JSONObject report) {
    JSONObject current = report.getJSONObject("current");
    JSONObject daily = report.getJSONObject("daily");
    observed=LocalDateTime.parse(current.getString("time"));
    sunrise=LocalDateTime.parse(daily.getJSONArray("sunrise").getString(0));
    sunset=LocalDateTime.parse(daily.getJSONArray("sunset").getString(0));
    if (report.getInt("utc_offset_seconds")!=28800 || !sunrise.isBefore(sunset)
        || !sunrise.toLocalDate().equals(observed.toLocalDate())
        || !sunset.toLocalDate().equals(observed.toLocalDate())) {
      throw new IllegalArgumentException("Unexpected forecast date or time zone");
    }
    code=current.getInt("weather_code");
    temperature=round(current.getFloat("temperature_2m"));
    cover=constrain(current.getFloat("cloud_cover")/100,0,1);
    fog=code==45 || code==48 ? 1 : 0;
    boolean flurries=code>=71 && code<=77 || code==85 || code==86;
    boolean rain=code>=51 && code<=67 || code>=80 && code<=82 || code>=95;
    snow=constrain(max(flurries?0.32f:0,current.getFloat("snowfall")*3),0,1);
    float mm=max(current.getFloat("precipitation"),current.getFloat("rain"));
    wet=constrain(max(rain?0.22f:0,sqrt(max(0,mm))*0.72f),0,1);
    float speed=constrain(current.getFloat("wind_speed_10m")/3.6f,0,25);
    float angle=radians(current.getFloat("wind_direction_10m"));
    windX=-sin(angle)*speed;
    windZ=cos(angle)*speed;
  }

  boolean currentAt(LocalDateTime now) {
    return observed.toLocalDate().equals(now.toLocalDate()) &&
           abs((int)ChronoUnit.MINUTES.between(observed,now))<90;
  }

  String description() {
    if(code>=95) return "雷雨";
    if(snow>0) return "雪";
    if(wet>0) return code<60?"小雨":"雨";
    if(fog>0) return "雾";
    if(code==3) return "阴";
    if(code==2) return "多云";
    return code==1?"晴间多云":"晴";
  }
}

class ShanghaiSky {
  final ZoneId zone=ZoneId.of("Asia/Shanghai");
  final String endpoint="https://api.open-meteo.com/v1/forecast?latitude=31.2304&longitude=121.4737&current=temperature_2m,weather_code,cloud_cover,precipitation,rain,snowfall,wind_speed_10m,wind_direction_10m&daily=sunrise,sunset&timezone=Asia%2FShanghai&forecast_days=1";
  final float latitude=radians(31.2304f), longitude=121.4737f;
  volatile ShanghaiWeather latest;
  volatile long refreshAt;
  volatile boolean fetching;
  long checkedSecond=-1;
  int sunrise, sunset, minute;
  float day,night,clouds,wet,snow,fog,windX,windZ;
  final PVector sun=new PVector();
  String status="", times="";
  int mode;
  final String[] names={"上海实况","日光预览","夜景预览","暮色预览"};

  ShanghaiSky() { update(); }

  void update() {
    long now=System.currentTimeMillis();
    if(now/1000==checkedSecond) return;
    checkedSecond=now/1000;
    LocalDateTime shanghai=ZonedDateTime.now(zone).toLocalDateTime();
    ShanghaiWeather weather=latest;
    if(weather!=null && !weather.currentAt(shanghai)) weather=null;
    computeSun(shanghai,weather);
    clouds=weather!=null?weather.cover:0.32f;
    wet=weather!=null?weather.wet:0;
    snow=weather!=null?weather.snow:0;
    fog=weather!=null?weather.fog:0;
    windX=weather!=null?weather.windX:1;
    windZ=weather!=null?weather.windZ:0;
    String forecast=weather!=null ? weather.description()+"  "+weather.temperature+"°C"
      : (refreshAt==0?"天气同步中":"天气离线");
    status="上海   "+clock(minute)+"     "+forecast;
    times="日出  "+clock(sunrise)+"      日落  "+clock(sunset)+(weather==null?"   ·  估算":"   ·  Open-Meteo");
    if(!fetching && (now>=refreshAt || (latest!=null && weather==null))) refresh();
  }

  int minutes(LocalDateTime time) { return time.getHour()*60+time.getMinute(); }
  String clock(int value) {return nf(value/60,2)+":"+nf(value%60,2);}

  // Solar declination and equation of time at local noon. Use the daily
  // almanac when available, and apparent sunrise (-0.833 deg) offline.
  void computeSun(LocalDateTime now,ShanghaiWeather weather) {
    minute=minutes(now);
    float yearPhase=TWO_PI*(now.getDayOfYear()-1)/now.toLocalDate().lengthOfYear();
    float eq=229.18f*(0.000075f+0.001868f*cos(yearPhase)-0.032077f*sin(yearPhase)
             -0.014615f*cos(2*yearPhase)-0.040849f*sin(2*yearPhase));
    float dec=0.006918f-0.399912f*cos(yearPhase)+0.070257f*sin(yearPhase)
             -0.006758f*cos(2*yearPhase)+0.000907f*sin(2*yearPhase)
             -0.002697f*cos(3*yearPhase)+0.00148f*sin(3*yearPhase);
    float noon=720-4*(longitude-120)-eq;
    float halfDay=4*degrees(acos((sin(radians(-0.833f))-sin(latitude)*sin(dec))/(cos(latitude)*cos(dec))));
    sunrise=weather==null?round(noon-halfDay):minutes(weather.sunrise);
    sunset=weather==null?round(noon+halfDay):minutes(weather.sunset);
    float m=minute+now.getSecond()/60f;
    float hourAngle=radians((m-(sunrise+sunset)*0.5f)*0.25f);
    sun.set(-cos(dec)*sin(hourAngle),
      -sin(latitude)*sin(dec)-cos(latitude)*cos(dec)*cos(hourAngle),
      sin(latitude)*cos(dec)*cos(hourAngle)-cos(latitude)*sin(dec));
    float horizon=min(m-sunrise,sunset-m);
    day=smooth(-5,48,horizon);
    night=1-smooth(-40,2,horizon);
  }

  float smooth(float low,float high,float value) {
    float t=constrain((value-low)/(high-low),0,1);
    return t*t*(3-2*t);
  }

  void refresh() {
    fetching=true;
    Thread worker=new Thread(new Runnable() {
      public void run() {
        java.net.HttpURLConnection connection=null;
        long delay=180000L;
        try {
          connection=(java.net.HttpURLConnection)java.net.URI.create(endpoint).toURL().openConnection();
          connection.setConnectTimeout(4500);
          connection.setReadTimeout(6500);
          connection.setRequestProperty("User-Agent","ChordMuseum/2.1 (AP CSA classroom)");
          try (java.io.InputStream stream=connection.getInputStream()) {
            String body=new String(stream.readNBytes(65536),java.nio.charset.StandardCharsets.UTF_8);
            ShanghaiWeather result=new ShanghaiWeather(JSONObject.parse(body));
            if(!result.currentAt(LocalDateTime.now(zone))) throw new java.io.IOException("Stale weather report");
            latest=result;
            delay=900000L;
            println("[Shanghai] "+result.observed+" "+result.description()+" "+result.temperature+" C");
          }
        } catch(Exception problem) {
          if(latest!=null && !latest.currentAt(LocalDateTime.now(zone))) latest=null;
          println("[Shanghai] "+problem.getMessage()+" (retry in 3 min)");
        } finally {
          if(connection!=null) connection.disconnect();
          refreshAt=System.currentTimeMillis()+delay;
          fetching=false;
        }
      }
    },"Shanghai forecast");
    worker.setDaemon(true);
    worker.start();
  }
}
