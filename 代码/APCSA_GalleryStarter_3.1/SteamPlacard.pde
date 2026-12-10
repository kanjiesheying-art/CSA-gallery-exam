// Both rooms interpolate the original drawings on each gallery frame (target 60 fps).
class SteamPlacard {
  private PImage sheet;
  private PShader inbetween;
  private PFont labelFont;
  private String currentTitle;
  private float elapsed;
  private int lastTick;
  private boolean rightSide;
  private float cardScale;

  SteamPlacard() {
    sheet = loadImage("steam_dialog.png");
    inbetween = loadShader("placard_interpolate.glsl");
    inbetween.set("motionMap", loadImage("placard_motion.png"));
    labelFont = createFont("Microsoft YaHei", 30, true);
  }

  public boolean isReady() {
    return sheet != null && sheet.width == 1640 && sheet.height == 3570;
  }

  public void advance(boolean opening, int now) {
    float dt = max(0, now - lastTick) * 0.001f;
    lastTick = now;
    elapsed = constrain(elapsed + (opening ? dt : -dt), 0, 13 / 15.0f + 0.34f);
    if (isClosed()) currentTitle = null;
  }

  public boolean isClosed() {
    return elapsed == 0;
  }

  public void display(String title, String artist, String medium, String form, String context,
                      PImage thumb, float distance, boolean expanded, boolean preferRight, GalleryLight light) {
    pushStyle();
    textFont(labelFont);
    noStroke();
    if (!expanded && isClosed()) {
      textSize(16);
      textAlign(LEFT, CENTER);
      String hint = title + "    [P] 展开 / Open";
      fill(35, 28, 29, 236);
      rect(24, height - 93, textWidth(hint) + 36, 40, 6);
      fill(255, 219, 168);
      text(hint, 42, height - 73);
      popStyle();
      return;
    }

    if (!title.equals(currentTitle)) {
      currentTitle = title;
      rightSide = preferRight;
      textSize(13.5f);
      float preferred = constrain(0.80f + textWidth(context)/10000f, 0.83f, 0.96f);
      cardScale = min(preferred, min(width*0.53f/820, (height-290)/510f));
    }
    // The source drawings are 1/15 s apart. Keep their timing and the held end poses.
    float position = constrain(elapsed * 15.0f - 3, 0, 13);
    int pose = floor(position);
    float fraction = position - pose;
    int u = (pose % 2) * 820;
    int v = (pose / 2) * 510;

    pushMatrix();
    translate(rightSide ? width-12-820*cardScale : 12, height-32-485*cardScale);
    scale(cardScale);
    imageMode(CORNER);
    noTint();
    if (fraction > 0) {
      inbetween.set("firstTile", (float)(pose % 2), (float)(pose / 2));
      inbetween.set("nextTile", (float)((pose + 1) % 2), (float)((pose + 1) / 2));
      inbetween.set("fraction", fraction);
      shader(inbetween);
    }
    image(sheet, 0, 0, 820, 510, u, v, u + 820, v + 510);
    if (fraction > 0) resetShader();
    if (elapsed >= 13 / 15.0f) {
      float fade = constrain((elapsed - 13 / 15.0f) / 0.34f, 0, 1);
      fade = fade * fade * (3 - 2 * fade);
      drawLabel(title, artist, medium, form, context, thumb, distance, fade, light);
    }
    popMatrix();
    popStyle();
  }

  private void drawLabel(String title, String artist, String medium, String form, String context,
                         PImage thumb, float distance, float fade, GalleryLight light) {
    // Shade only the inner folds of the illustration so the diagonal stays behind the text.
    fill(27, 22, 24, 175 * fade);
    beginShape();
    vertex(120, 134); vertex(248, 116); vertex(479, 152); vertex(633, 134);
    vertex(615, 225); vertex(633, 314); vertex(479, 335);
    vertex(247, 300); vertex(146, 313);
    endShape(CLOSE);

    // The first line of each Room 2 description is its English title.
    int splitAt = form.indexOf('\n');
    String english = splitAt < 0 ? "" : form.substring(0, splitAt);
    String chinese = form.substring(splitAt + 1);
    float opacity = 255 * fade;
    textAlign(LEFT, BASELINE);
    textSize(19);
    int brass = lerpColor(#FFE1AC, color(light.getSpotRed(),light.getSpotGreen(),light.getSpotBlue()), 0.23f);
    fill(brass, opacity);
    text(title, 150, 172);
    float englishX = 164 + textWidth(title);
    textSize(16);
    text(english, englishX, 172);

    textSize(12.5f);
    fill(232, 199, 182, opacity);
    String credit = artist + "  ·  " + medium;
    String controls = round(distance) + " units   [P] 收起";
    float creditWidth = 602 - 150 - textWidth(controls) - 12;
    float creditSize = min(12.5f, 12.5f * creditWidth / max(1, textWidth(credit)));
    textSize(creditSize);
    text(credit, 150, 193);
    textSize(12.5f);
    textAlign(RIGHT, BASELINE);
    text(controls, 602, 193);

    if (thumb != null) {
      float fit = min(82.0f / thumb.width, 90.0f / thumb.height);
      float w = fit * thumb.width;
      float h = fit * thumb.height;
      tint(255, opacity);
      image(thumb, 191 - w / 2, 251 - h / 2, w, h);
      noTint();
    }
    textAlign(LEFT, TOP);
    if (splitAt < 0) {
      // Room 1 has two Chinese paragraphs. Wrap by glyph so a line can break without spaces.
      textSize(14);
      fill(255, 247, 233, opacity);
      float bodyX = thumb == null ? 156 : 245;
      float nextY = drawWrappedParagraph(form, bodyX, 201, 602 - bodyX);
      fill(223, 233, 226, opacity);
      drawWrappedParagraph(context, bodyX, nextY + 2, 602 - bodyX);
      return;
    }
    textSize(15);
    textLeading(19);
    fill(255, 247, 233, opacity);
    if (textWidth(chinese) > 357) {
      int cut = chinese.indexOf('。');
      if (cut < 0 || cut == chinese.length() - 1) cut = chinese.indexOf('，');
      if (cut >= 0) {
        chinese = chinese.substring(0, cut + 1) + "\n" + chinese.substring(cut + 1);
      }
    }
    text(chinese, 245, 204, 357, 41);
    textSize(13.5f);
    textLeading(15);
    fill(223, 233, 226, opacity);
    text(context, 245, 241, 357, 65);
  }

  private float drawWrappedParagraph(String paragraph, float x, float y, float maxWidth) {
    int start = 0;
    float lineWidth = 0;
    for (int i = 0; i < paragraph.length(); i++) {
      float glyphWidth = textWidth(paragraph.charAt(i));
      if (lineWidth + glyphWidth > maxWidth && i > start) {
        text(paragraph.substring(start, i), x, y);
        y += 17;
        start = i;
        lineWidth = 0;
      }
      lineWidth += glyphWidth;
    }
    text(paragraph.substring(start), x, y);
    return y + 17;
  }
}
