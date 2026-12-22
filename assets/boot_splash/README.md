The engine and Web download screen share a 1024 × 576 indexed PNG of
`assets/storybook/welcome.webp`. The plain file lives under `.gdignore`
so Godot does not import a second texture. Its Web exporter expands the
palette, so `tools/build_web.sh` copies the small original back to `index.png`.

To refresh the splash after replacing the welcome painting, run from the
project root with ImageMagick 6 and verify the size stays under 300 KB.

```sh
convert assets/storybook/welcome.webp -resize 1024x +dither -colors 160 -depth 8 -strip -define png:compression-level=9 PNG8:assets/boot_splash/boot_splash.png
```

The page includes the contents of `assets/storybook/bloom.svg` inside
`#gg-bloom` so the flower animates before the game can read its assets.
Keep the copies identical. The loading screen tests check this.
