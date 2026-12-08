---
quick_id: 261208-gco
status: complete
commits:
  - e073ae1fe
---

# Quick 261208-gco: recognize Live Text one page at a time and never restart a running page

Live Text recognizes the loaded pages one at a time, nearest the page being read first, never cancels and restarts a page
whose recognition is running, and on a change of the loaded pages analyzes only the newly loaded ones.

## What changed

- `LiveTextHandler` holds a queue of waiting pages (`queuedRecognitions`) and at most one running recognition
  (`recognition`). `analyzeImage` queues a page: a waiting page asked for again is replaced by the newer request, the
  running page asked for again is ignored. `recognizeNext` starts the queued page nearest the page being read when none
  runs. The entry is dropped when the recognition ends, by result (`recognized`) or by failure, and `recognizeNext`
  follows. `cancelRequests` cancels the running recognition and empties the queue; a cancelled recognition touches no
  state afterwards.
- `LiveTextPageOrder` (in `LiveTextTranslation`) is the translator's ranking, the page after the page being read before
  the page before it at the same distance, as one public function. The translator's queue and the handler's use it.
- `needsAnalysis` is false for a page that is waiting or running, so the reader does not decode its image again for a
  page already asked for.
- `ReadingView` analyzes `pagesToAnalyze(loadedBefore:loadedNow:)` when `webImageLoadSuccessIndices` changes (the pages
  newly loaded, nearest the page being read first), and every loaded page once when Live Text is turned on.
- The recognizer is injected: `LiveTextHandler(recognizer:)`, whose default is the Vision call that was there.

## Tests

`LiveTextRecognitionQueueTests` (9, with an injected recognizer that records its calls and holds each until released;
no Vision, no timed wait): twelve pages asked for at once never have more than one recognition in flight and all end
recognized; the waiting pages run nearest the page being read first (1, 3, 4, 2, 5, 6 for pages 1 to 6 at page 3), and
the order follows the page being read while pages wait; asking again for the running page starts nothing and cancels
nothing; a waiting page asked for again runs once; a recognized page needs no more analysis; a failure drops the entry
and the next page goes on; `cancelRequests` stops the running page and drops the waiting ones; `pagesToAnalyze` lists
only new pages, nearest first.

`ReadingFeatureTests`, `LiveTextTranslationTests` and `AppToolsTests` (the FeatureTests plan on an iOS 27.2 iPhone
simulator of its own): 293 tests, all passed, 0 compiler warnings. A first run of the new suite failed two expectations
that asked `needsAnalysis` of a recognized page with Live Text off (the page is then not settled for translation, as
before); the suite's handler now turns Live Text on, and the run above is the next one.

## Branch checks

The three quick tasks of this branch (261208-fvp, 261208-g5u, 261208-gco) were checked together on the final tree:

- `Scripts/lint/lint_check.py` (all test plans built fresh, SwiftLint over every module, the storage isolation rule):
  no compiler warning or error, no SwiftLint violation in any target, no break of the rule (all eight plans of the scheme built: FeatureTests, VisualTests, SnapshotMatrix, LiveCheck, UITests, UITests-iPad, AppshotCapture).
- Targets run: `NetworkingFeatureTests` (190 tests), `ReadingFeatureTests`, `LiveTextTranslationTests` and
  `AppToolsTests` (293 tests), all passed.

## Not verified

- Vision itself: the crash is inside Apple's framework and one device produced it. Fewer and serial recognitions are the
  design fix; that it removes these crashes is not proven.
- The reader still decodes each loaded page's image in its own task when Live Text starts; decoded images wait in the
  queue (as the translator's already do), so memory at turn-on is as before, not lower.
- Pages that were loaded while Live Text was on and failed to recognize are not retried until Live Text is turned off
  and on again (before, every change of the loaded set retried them).
