#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_PATH="${1:-$ROOT_DIR/outputs/EyeRest.app/Contents/Resources/AppIcon.icns}"
PREVIEW_PNG="${PREVIEW_PNG:-}"
ICONSET_DIR="$ROOT_DIR/.build/AppIcon.iconset"
GENERATOR_SOURCE="$ROOT_DIR/.build/generate_icon.m"
GENERATOR_BIN="$ROOT_DIR/.build/generate_icon"

mkdir -p "$ROOT_DIR/.build" "$(dirname "$OUTPUT_PATH")"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

cat > "$GENERATOR_SOURCE" <<'OBJC'
#import <Cocoa/Cocoa.h>

static NSColor *C(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
    return [NSColor colorWithSRGBRed:r green:g blue:b alpha:a];
}

static NSBezierPath *SquirclePath(NSRect rect, CGFloat radius) {
    return [NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius];
}

static void DrawRadialGlow(CGPoint center, CGFloat radius, NSColor *inner, NSColor *outer) {
    NSGradient *g = [[NSGradient alloc] initWithStartingColor:inner endingColor:outer];
    [g drawFromCenter:center radius:0 toCenter:center radius:radius options:0];
}

static void DrawIcon(CGFloat s) {
    NSRect canvas = NSMakeRect(0, 0, s, s);
    [[NSColor clearColor] setFill];
    NSRectFill(canvas);

    // Authentic macOS Big Sur / Tahoe icon grid inset (~9.7% margin)
    CGFloat inset = s * 0.088;
    NSRect tile = NSInsetRect(canvas, inset, inset);
    CGFloat tileSize = tile.size.width;
    CGFloat radius = tileSize * 0.228;
    NSBezierPath *tilePath = SquirclePath(tile, radius);

    // Outer ambient drop shadow
    [NSGraphicsContext saveGraphicsState];
    NSShadow *tileShadow = [[NSShadow alloc] init];
    tileShadow.shadowOffset = NSMakeSize(0, -s * 0.022);
    tileShadow.shadowBlurRadius = s * 0.045;
    tileShadow.shadowColor = C(0.02, 0.14, 0.19, 0.36);
    [tileShadow set];
    [C(0.06, 0.26, 0.36, 1.0) setFill];
    [tilePath fill];
    [NSGraphicsContext restoreGraphicsState];

    // Layered luminous ocean-to-mint atmospheric backdrop
    [NSGraphicsContext saveGraphicsState];
    [tilePath addClip];

    NSGradient *baseBg = [[NSGradient alloc] initWithColorsAndLocations:
                          C(0.05, 0.22, 0.34, 1.0), 0.0,
                          C(0.08, 0.45, 0.56, 1.0), 0.46,
                          C(0.24, 0.72, 0.68, 1.0), 0.85,
                          C(0.50, 0.86, 0.76, 1.0), 1.0,
                          nil];
    [baseBg drawInRect:tile angle:58.0];

    // Soft top-right warm sunlight aura
    DrawRadialGlow(
        CGPointMake(tile.origin.x + tileSize * 0.78, tile.origin.y + tileSize * 0.80),
        tileSize * 0.54,
        C(0.98, 0.95, 0.72, 0.44),
        C(0.98, 0.95, 0.72, 0.0)
    );

    // Deep bottom-left lagoon depth glow
    DrawRadialGlow(
        CGPointMake(tile.origin.x + tileSize * 0.18, tile.origin.y + tileSize * 0.16),
        tileSize * 0.58,
        C(0.02, 0.14, 0.28, 0.52),
        C(0.02, 0.14, 0.28, 0.0)
    );

    // Translucent layered breathing hills / horizon waves
    NSBezierPath *waveBack = [NSBezierPath bezierPath];
    [waveBack moveToPoint:NSMakePoint(tile.origin.x - 4, tile.origin.y + tileSize * 0.30)];
    [waveBack curveToPoint:NSMakePoint(tile.origin.x + tileSize + 4, tile.origin.y + tileSize * 0.26)
             controlPoint1:NSMakePoint(tile.origin.x + tileSize * 0.32, tile.origin.y + tileSize * 0.42)
             controlPoint2:NSMakePoint(tile.origin.x + tileSize * 0.68, tile.origin.y + tileSize * 0.16)];
    [waveBack lineToPoint:NSMakePoint(tile.origin.x + tileSize + 4, tile.origin.y - 4)];
    [waveBack lineToPoint:NSMakePoint(tile.origin.x - 4, tile.origin.y - 4)];
    [waveBack closePath];
    [C(1.0, 1.0, 1.0, 0.10) setFill];
    [waveBack fill];

    NSBezierPath *waveFront = [NSBezierPath bezierPath];
    [waveFront moveToPoint:NSMakePoint(tile.origin.x - 4, tile.origin.y + tileSize * 0.19)];
    [waveFront curveToPoint:NSMakePoint(tile.origin.x + tileSize + 4, tile.origin.y + tileSize * 0.24)
              controlPoint1:NSMakePoint(tile.origin.x + tileSize * 0.36, tile.origin.y + tileSize * 0.11)
              controlPoint2:NSMakePoint(tile.origin.x + tileSize * 0.64, tile.origin.y + tileSize * 0.32)];
    [waveFront lineToPoint:NSMakePoint(tile.origin.x + tileSize + 4, tile.origin.y - 4)];
    [waveFront lineToPoint:NSMakePoint(tile.origin.x - 4, tile.origin.y - 4)];
    [waveFront closePath];
    [C(0.03, 0.18, 0.26, 0.18) setFill];
    [waveFront fill];

    // Specular glass top edge highlight on backdrop (drawn behind the eye)
    NSBezierPath *topGloss = [NSBezierPath bezierPathWithOvalInRect:
                              NSMakeRect(tile.origin.x - tileSize * 0.10,
                                         tile.origin.y + tileSize * 0.62,
                                         tileSize * 1.20,
                                         tileSize * 0.60)];
    [C(1.0, 1.0, 1.0, 0.09) setFill];
    [topGloss fill];

    // Soft concentric breathing halo behind the eye
    CGPoint eyeCenter = CGPointMake(tile.origin.x + tileSize * 0.50, tile.origin.y + tileSize * 0.52);
    DrawRadialGlow(eyeCenter, tileSize * 0.42, C(1.0, 1.0, 1.0, 0.22), C(1.0, 1.0, 1.0, 0.0));

    NSBezierPath *haloRing = [NSBezierPath bezierPathWithOvalInRect:
                              NSMakeRect(eyeCenter.x - tileSize * 0.34, eyeCenter.y - tileSize * 0.34,
                                         tileSize * 0.68, tileSize * 0.68)];
    [haloRing setLineWidth:MAX(1.0, tileSize * 0.012)];
    [C(1.0, 1.0, 1.0, 0.20) setStroke];
    [haloRing stroke];

    // Sculpted serene eye silhouette
    CGFloat ex = eyeCenter.x;
    CGFloat ey = eyeCenter.y;
    CGFloat halfW = tileSize * 0.345;
    CGFloat halfH = tileSize * 0.215;

    NSBezierPath *eye = [NSBezierPath bezierPath];
    [eye moveToPoint:NSMakePoint(ex - halfW, ey)];
    [eye curveToPoint:NSMakePoint(ex, ey + halfH)
        controlPoint1:NSMakePoint(ex - halfW * 0.68, ey + halfH * 0.72)
        controlPoint2:NSMakePoint(ex - halfW * 0.34, ey + halfH)];
    [eye curveToPoint:NSMakePoint(ex + halfW, ey)
        controlPoint1:NSMakePoint(ex + halfW * 0.34, ey + halfH)
        controlPoint2:NSMakePoint(ex + halfW * 0.68, ey + halfH * 0.72)];
    [eye curveToPoint:NSMakePoint(ex, ey - halfH)
        controlPoint1:NSMakePoint(ex + halfW * 0.68, ey - halfH * 0.72)
        controlPoint2:NSMakePoint(ex + halfW * 0.34, ey - halfH)];
    [eye curveToPoint:NSMakePoint(ex - halfW, ey)
        controlPoint1:NSMakePoint(ex - halfW * 0.34, ey - halfH)
        controlPoint2:NSMakePoint(ex - halfW * 0.68, ey - halfH * 0.72)];
    [eye closePath];

    [NSGraphicsContext saveGraphicsState];
    NSShadow *eyeShadow = [[NSShadow alloc] init];
    eyeShadow.shadowOffset = NSMakeSize(0, -tileSize * 0.025);
    eyeShadow.shadowBlurRadius = tileSize * 0.065;
    eyeShadow.shadowColor = C(0.01, 0.16, 0.22, 0.34);
    [eyeShadow set];
    [C(1.0, 1.0, 1.0, 0.96) setFill];
    [eye fill];
    [NSGraphicsContext restoreGraphicsState];

    // Subtle pearlescent gradient inside eye sclera
    [NSGraphicsContext saveGraphicsState];
    [eye addClip];
    NSGradient *scleraGrad = [[NSGradient alloc] initWithStartingColor:C(1.0, 1.0, 1.0, 0.98)
                                                           endingColor:C(0.86, 0.96, 0.95, 0.98)];
    [scleraGrad drawInRect:eye.bounds angle:-90.0];

    // Deep luminous iris
    CGFloat irisR = tileSize * 0.142;
    NSRect irisRect = NSMakeRect(ex - irisR, ey - irisR, irisR * 2, irisR * 2);
    NSBezierPath *irisPath = [NSBezierPath bezierPathWithOvalInRect:irisRect];
    [NSGraphicsContext saveGraphicsState];
    [irisPath addClip];
    NSGradient *irisGrad = [[NSGradient alloc] initWithColorsAndLocations:
                            C(0.04, 0.22, 0.32, 1.0), 0.0,
                            C(0.07, 0.44, 0.54, 1.0), 0.55,
                            C(0.32, 0.80, 0.72, 1.0), 1.0,
                            nil];
    [irisGrad drawInRect:irisRect angle:65.0];
    [NSGraphicsContext restoreGraphicsState];

    // Inner deep pupil
    CGFloat pupilR = tileSize * 0.068;
    NSBezierPath *pupilPath = [NSBezierPath bezierPathWithOvalInRect:
                               NSMakeRect(ex - pupilR, ey - pupilR, pupilR * 2, pupilR * 2)];
    [C(0.03, 0.15, 0.24, 0.92) setFill];
    [pupilPath fill];

    // Luminous specular catchlights (makes the eye feel alive & jewel-like)
    CGFloat hl1 = tileSize * 0.044;
    [C(1.0, 1.0, 1.0, 0.95) setFill];
    [[NSBezierPath bezierPathWithOvalInRect:
      NSMakeRect(ex + tileSize * 0.024, ey + tileSize * 0.024, hl1, hl1)] fill];

    CGFloat hl2 = tileSize * 0.020;
    [C(0.75, 0.98, 0.92, 0.80) setFill];
    [[NSBezierPath bezierPathWithOvalInRect:
      NSMakeRect(ex - tileSize * 0.054, ey - tileSize * 0.050, hl2, hl2)] fill];

    [NSGraphicsContext restoreGraphicsState];

    [NSGraphicsContext restoreGraphicsState];

    // Crisp Apple Liquid Glass inner rim stroke
    NSBezierPath *rim = SquirclePath(NSInsetRect(tile, MAX(0.5, s * 0.004), MAX(0.5, s * 0.004)), radius);
    [rim setLineWidth:MAX(1.0, s * 0.011)];
    [C(1.0, 1.0, 1.0, 0.34) setStroke];
    [rim stroke];
}

static BOOL WritePNG(NSString *path, NSInteger pixels) {
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                    pixelsWide:pixels
                                                                    pixelsHigh:pixels
                                                                 bitsPerSample:8
                                                               samplesPerPixel:4
                                                                      hasAlpha:YES
                                                                      isPlanar:NO
                                                                colorSpaceName:NSDeviceRGBColorSpace
                                                                  bytesPerRow:0
                                                                 bitsPerPixel:0];
    NSGraphicsContext *ctx = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    ctx.imageInterpolation = NSImageInterpolationHigh;
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:ctx];
    DrawIcon((CGFloat)pixels);
    [NSGraphicsContext restoreGraphicsState];

    NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    return [png writeToFile:path atomically:YES];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) return 64;
        NSString *iconsetPath = [NSString stringWithUTF8String:argv[1]];
        NSArray<NSArray *> *icons = @[
            @[@"icon_16x16.png", @16],
            @[@"icon_16x16@2x.png", @32],
            @[@"icon_32x32.png", @32],
            @[@"icon_32x32@2x.png", @64],
            @[@"icon_128x128.png", @128],
            @[@"icon_128x128@2x.png", @256],
            @[@"icon_256x256.png", @256],
            @[@"icon_256x256@2x.png", @512],
            @[@"icon_512x512.png", @512],
            @[@"icon_512x512@2x.png", @1024]
        ];
        for (NSArray *entry in icons) {
            NSString *path = [iconsetPath stringByAppendingPathComponent:entry[0]];
            if (!WritePNG(path, [entry[1] integerValue])) return 1;
        }
    }
    return 0;
}
OBJC

clang -fobjc-arc -framework Cocoa "$GENERATOR_SOURCE" -o "$GENERATOR_BIN"
"$GENERATOR_BIN" "$ICONSET_DIR"
/usr/bin/iconutil -c icns "$ICONSET_DIR" -o "$OUTPUT_PATH"

if [[ -n "$PREVIEW_PNG" ]]; then
  cp "$ICONSET_DIR/icon_512x512.png" "$PREVIEW_PNG"
fi

echo "$OUTPUT_PATH"
