# Arabic layer - deferred, not dropped

He asked for English now and Arabic later, so nothing here is wired. It is kept so the
Arabic pass is a short job, not a redo.

- `mapping_en_ar.json` - 115 English labels that appear in the screens, each with the
  Arabic wording Ziad actually sees in the live app today (taken from the harvest below).
  Applying it is a mechanical string replacement plus a `Directionality(textDirection:
  TextDirection.rtl)` wrapper in main.dart; I did exactly that once and reverted it on
  his instruction, so the shape is known to work.
- `arabic_from_live.json` - 384 Arabic strings decoded out of the compiled
  `public/main.dart.js` on the Worker. That bundle is the only copy of the Arabic
  wording; there is no source for it. A few entries are Flutter's own framework locale
  tables (weekday names, Uyghur/Persian month names) and should be ignored when mapping.

Note: the brand stays "Cupcake" in English, which is how he writes it.
