# tinyasr for Aroha

This branch is [dkaraush/tinyasr](https://github.com/dkaraush/tinyasr) with changes made on 2026-12-29 for subtitles in [Aroha](https://github.com/asashiki/aroha):

- Japanese gets a time for every character and Japanese full stops, as Chinese does. Without this, several sentences come out as one unit with one time.
- A file is cut at shorter pauses: 0.4 s for Japanese, 1.6 s for other languages (3 s before). Two short Japanese sentences decoded together often lost the first one.
- `apple/build.sh` builds an XCFramework for Macs with Apple silicon, iPhone, iPad and their simulator. The workflow `Apple frameworks` runs it.

The model files are unchanged. Everything is licensed under the GNU GPL, version 3 or later, as the original.
