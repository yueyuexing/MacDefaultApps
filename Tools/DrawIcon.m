#import <AppKit/AppKit.h>

static NSColor *col(int rgb, CGFloat alpha) {
  return [NSColor colorWithSRGBRed:((rgb >> 16) & 255) / 255.0
                             green:((rgb >> 8) & 255) / 255.0
                              blue:(rgb & 255) / 255.0
                             alpha:alpha];
}
static NSColor *c(int rgb) { return col(rgb, 1); }
static void save(void) { [NSGraphicsContext saveGraphicsState]; }
static void restore(void) { [NSGraphicsContext restoreGraphicsState]; }
static void fg(NSBezierPath *path, NSColor *color) {
  [color setFill];
  [path fill];
}
static void stroke(NSBezierPath *path, NSColor *t, CGFloat w) {
  [t setStroke];
  [path setLineWidth:w];
  [path stroke];
}
static void gradient(NSBezierPath *p, NSArray *a, CGFloat angle) {
  [[[NSGradient alloc] initWithColors:a] drawInBezierPath:p angle:angle];
}
static void glow(NSBezierPath *p, CGFloat x, CGFloat y, CGFloat r, NSColor *c) {
  save();
  [p addClip];
  [[[NSGradient alloc] initWithColors:@[ c, [c colorWithAlphaComponent:0] ]]
      drawFromCenter:NSMakePoint(x, y)
              radius:0
            toCenter:NSMakePoint(x, y)
              radius:r
             options:0];
  restore();
}
static void drawShadow(NSBezierPath *p, CGFloat x, CGFloat y, CGFloat blur,
                       int rgb, CGFloat a) {
  CGFloat sf = CGContextGetCTM(NSGraphicsContext.currentContext.CGContext).a;
  save();
  NSShadow *s = [NSShadow new];
  [s setShadowOffset:NSMakeSize(x * sf, y * sf)];
  [s setShadowBlurRadius:blur * sf];
  [s setShadowColor:col(rgb, a)];
  [s set];
  fg(p, c(rgb));
  restore();
}
#define P(a, b) NSMakePoint(a, b)
#define M(a, b) [p moveToPoint:P(a, b)]
#define L(a, b) [p lineToPoint:P(a, b)]
#define Z [p closePath]
#define B(a, b, c, d, e, f)                                                    \
  [p curveToPoint:P(e, f) controlPoint1:P(a, b) controlPoint2:P(c, d)]
static NSBezierPath *base(CGFloat inset) {
  NSBezierPath *p = [NSBezierPath bezierPath];
  CGFloat r = 264.0 - inset, k = 205.5 - 0.78 * inset, m = 100 + inset,
          n = 924 - inset;
  M(m + r, m);
  L(n - r, m);
  B(n - r + k, m, n, m + r - k, n, m + r);
  L(n, n - r);
  B(n, n - r + k, n - r + k, n, n - r, n);
  L(m + r, n);
  B(m + r - k, n, m, n - r + k, m, n - r);
  L(m, m + r);
  B(m, m + r - k, m + r - k, m, m + r, m);
  Z;
  return p;
}
static void place(CGFloat x, CGFloat y, CGFloat angle) {
  NSAffineTransform *t = [NSAffineTransform transform];
  [t translateXBy:x yBy:y];
  [t rotateByDegrees:angle];
  [t concat];
}
static void tile(void) {
  NSBezierPath *p = base(0);
  drawShadow(p, 0, -14, 27, 0x091441, .24);
  drawShadow(p, 0, -4, 9, 0x080f35, .15);
  gradient(p, @[ c(0x3698ff), c(0x263ee8), c(0x1d1399) ], -66);
  glow(p, 185, 889, 677, col(0x52d7ff, .75));
  glow(p, 850, 139, 606, col(0x9a53ff, .83));
  glow(p, 454, 254, 447, col(0x13108d, .34));
  save();
  [p addClip];
  stroke(p, col(0x0e146c, .31), 6);
  restore();
  save();
  [[base(3) copy] addClip];
  NSBezierPath *edge = [base(3) bezierPathByReversingPath];
  NSBezierPath *ring =
      [NSBezierPath bezierPathWithRect:NSMakeRect(0, 0, 1024, 1024)];
  [ring appendBezierPath:edge];
  [ring setWindingRule:NSWindingRuleEvenOdd];
  drawShadow(ring, 0, -5, 7, 0xccefff, .66);
  drawShadow(ring, 0, 7, 16, 0x120367, .45);
  restore();
  stroke(base(5), col(0xdce9ff, .31), 3);
  save();
  place(450, 523, 15);
  p = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(-195, -249, 390, 498)
                                      xRadius:57
                                      yRadius:57];
  drawShadow(p, -1, -17, 26, 0x0d0671, .51);
  drawShadow(p, 0, -4, 7, 0x0a0a92, .25);
  gradient(p, @[ c(0xa6fbff), c(0x34dafb), c(0x238eff) ], -72);
  stroke(p, col(0xe6faff, .53), 4);
  restore();
  save();
  place(565, 491, -6);
  p = [NSBezierPath bezierPath];
  M(-145, -256);
  L(145, -256);
  B(185, -256, 206, -234, 206, -194);
  L(206, 91);
  B(206, 107, 201, 118, 190, 129);
  L(79, 240);
  B(68, 251, 57, 256, 40, 256);
  L(-145, 256);
  B(-185, 256, -206, 234, -206, 194);
  L(-206, -194);
  B(-206, -234, -185, -256, -145, -256);
  Z;
  drawShadow(p, 3, -23, 37, 0x080b65, .47);
  drawShadow(p, 1, -6, 12, 0x071e7c, .24);
  gradient(p, @[ c(0xffffff), c(0xf8fbff), c(0xd5e3ff) ], -76);
  save();
  [p addClip];
  stroke(p, col(0xffffff, .75), 9);
  NSBezierPath *sheet = p;
  p = [NSBezierPath bezierPath];
  M(39, 258);
  B(53, 254, 61, 245, 61, 227);
  L(61, 162);
  B(61, 128, 80, 111, 113, 111);
  L(177, 111);
  B(196, 111, 205, 102, 208, 87);
  L(225, 127);
  L(69, 280);
  Z;
  drawShadow(p, -3, -10, 16, 0x2b4fa0, .25);
  drawShadow(p, 0, -2, 4, 0x243791, .16);
  gradient(p, @[ c(0xf5faff), c(0xc3dcff), c(0x91b8ff) ], 44);
  restore();
  stroke(sheet, col(0xffffff, .57), 3);
  place(-2, -31, 6);
  p = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(-129, -129, 258, 258)];
  drawShadow(p, 0, -5, 10, 0x445aa9, .22);
  gradient(p, @[ c(0x26b6ff), c(0x1e73ff), c(0x3e34e6) ], -67);
  glow(p, 75, -118, 145, col(0x635eff, .56));
  stroke(p, col(0x1541ad, .17), 2);
  p = [NSBezierPath bezierPath];
  M(-65, -2);
  L(-19, -46);
  L(69, 46);
  [p setLineCapStyle:NSLineCapStyleRound];
  [p setLineJoinStyle:NSLineJoinStyleRound];
  stroke(p, c(0xffffff), 36);
  restore();
}
int main() {
  @autoreleasepool {
    for (int sz = 16; sz <= 512; sz *= 2)
      for (int i = 1; i <= 2; i++) {
        int n = sz * i;
        NSBitmapImageRep *b = [[NSBitmapImageRep alloc]
            initWithBitmapDataPlanes:NULL
                          pixelsWide:n
                          pixelsHigh:n
                       bitsPerSample:8
                     samplesPerPixel:4
                            hasAlpha:YES
                            isPlanar:NO
                      colorSpaceName:NSDeviceRGBColorSpace
                         bytesPerRow:0
                        bitsPerPixel:0];
        save();
        NSGraphicsContext *ctx =
            [NSGraphicsContext graphicsContextWithBitmapImageRep:b];
        [NSGraphicsContext setCurrentContext:ctx];
        [ctx setShouldAntialias:YES];
        CGContextScaleCTM(ctx.CGContext, n / 1024.0, n / 1024.0);
        tile();
        restore();
        NSData *d = [b representationUsingType:NSBitmapImageFileTypePNG
                                    properties:@{}];
        NSString *file =
            [NSString stringWithFormat:@"Manager.iconset/icon_%dx%d%@.png", sz,
                                       sz, i == 1 ? @"" : @"@2x"];
        if (sz != 64)
          [d writeToFile:file atomically:YES];
      }
  }
  return 0;
}
