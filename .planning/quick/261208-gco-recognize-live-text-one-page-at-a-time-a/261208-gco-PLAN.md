---
quick_id: 261208-gco
type: quick
files_modified:
  - AppPackage/Sources/ReadingFeature/Support/LiveTextHandler.swift
  - AppPackage/Sources/ReadingFeature/ReadingView.swift
  - AppPackage/Sources/LiveTextTranslation/LiveTextTranslator.swift
  - AppPackage/Tests/ReadingFeatureTests/LiveTextRecognitionQueueTests.swift
---

# Quick 261208-gco: recognize Live Text one page at a time and never restart a running page

## Cause

Four crash reports from one device (a self-built Debug build) end inside Vision's text recognition, with 84 to 100
threads: a text decoder initialized while another was being set up (`insertObject:atIndex:` of nil) and a polyline freed
on a Swift concurrency job. The crash is in Apple's code; the app supplies the pressure:

- `ReadingView` ran `analyzeImageForLiveText` for every loaded page when Live Text was turned on and for every loaded
  page again at each change of `webImageLoadSuccessIndices`.
- `needsAnalysis` stays true while a page's recognition runs (its groups are not there yet), and `analyzeImage` then
  cancelled the page's task and started another. Each page load therefore cancelled and restarted every page in
  progress, and a cancelled `RecognizeTextRequest` may still be shutting down inside Vision.
- Every task was `@concurrent`, so N pages meant N recognitions in parallel.

## Design

- `LiveTextHandler` keeps a queue of waiting pages and at most one running recognition, the way
  `LiveTextTranslator` hands pages to its session: `analyzeImage` queues the page (a repeat request of a waiting page
  replaces it, a repeat request of the running page is dropped, never restarted); `recognizeNext` takes the queued page
  nearest the page being read when none runs; the entry is dropped when the recognition ends, by result or by failure.
- The order is `LiveTextPageOrder`, the translator's own ranking (nearest first, the page after before the page
  before), now one public function that both use.
- `needsAnalysis` is false for a page that is waiting or running, so the reader does not decode its image again.
- `ReadingView` analyzes only the newly loaded pages when the loaded set changes (`pagesToAnalyze`, nearest the page
  being read first); turning Live Text on still analyzes every loaded page, once.
- The recognizer is injected (`LiveTextHandler.TextRecognizer`, default Vision), so tests never reach Vision.
- `cancelRequests` (the reader closing) cancels the running recognition and empties the queue.

## Tasks

1. `LiveTextPageOrder` in `LiveTextTranslator.swift`; the translator uses it.
2. `LiveTextHandler`: queue, one running recognition, injected recognizer, `needsAnalysis`, `pagesToAnalyze`,
   `waitForRecognitions`.
3. `ReadingView`: the two triggers.
4. `LiveTextRecognitionQueueTests`: many pages at once never run more than one recognition; nearest the reading page
   first, and the order follows the page being read; a request for a running page does not restart it (no cancellation,
   one call); a waiting page asked for again runs once; a failure drops the entry and the next page goes on; cancelling
   stops the running page and drops the waiting ones; `pagesToAnalyze` lists only new pages, nearest first.

verify: `ReadingFeatureTests`, `LiveTextTranslationTests`, `AppToolsTests`, the repository's lint.
