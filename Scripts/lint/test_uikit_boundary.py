"""The `uikit_boundary` SwiftLint rule: what its regex catches, what it leaves alone, and that its allow-list names
paths that exist. The rule block is read from `.swiftlint.yml` with a small line parser, so no YAML library is
needed."""
from pathlib import Path
import re
import shutil
import tempfile
import unittest

import public_api_check

ROOT = Path(__file__).resolve().parents[2]
CONFIG = ROOT / '.swiftlint.yml'
RULE = 'uikit_boundary'


def rule_block():
    """The lines of the rule's block: from its key to the next key at the same indentation."""
    lines = CONFIG.read_text().splitlines()
    start = next(i for i, line in enumerate(lines) if line == f'  {RULE}:')
    block = []
    for line in lines[start + 1:]:
        if re.match(r'^  \S', line) and not line.startswith('  #'):
            break
        block.append(line)
    return block


def regex():
    for line in rule_block():
        match = re.match(r"^    regex: '(.*)'$", line)
        if match:
            return re.compile(match.group(1).replace("''", "'"))
    raise AssertionError('the rule has no single-quoted regex line')


def excluded():
    """The entries under `excluded:` (not `excluded_match_kinds:`), with YAML's backslash escapes undone."""
    entries = []
    inside = False
    for line in rule_block():
        if re.match(r'^    excluded:\s*$', line):
            inside = True
        elif re.match(r'^    \S', line):
            inside = False
        elif inside:
            match = re.match(r'^      - "(.*)"$', line)
            if match:
                entries.append(match.group(1).replace('\\\\', '\\'))
    return entries


def allowed_names():
    """The `NS` names the regex's lookahead lets through, as written in the rule (`NS` and the entry)."""
    alternation = re.search(r'\\bNS\(\?!\(\?:([^)]*)\)\\b\)', next(
        line for line in rule_block() if line.startswith('    regex:')
    ))
    assert alternation, 'the rule has no allow list of NS names'
    return ['NS' + name for name in alternation.group(1).split('|')]


def match_kinds():
    kinds = []
    inside = False
    for line in rule_block():
        if re.match(r'^    excluded_match_kinds:\s*$', line):
            inside = True
        elif re.match(r'^    \S', line):
            inside = False
        elif inside:
            match = re.match(r'^      - (\w+)$', line)
            if match:
                kinds.append(match.group(1))
    return kinds


class RegexTests(unittest.TestCase):
    MUST_MATCH = [
        'import UIKit',
        'public import UIKit',
        'import AppKit',
        'import BackgroundTasks',
        'let image: UIImage',
        'let color = UIColor.red',
        'struct Anchor: UIViewRepresentable {',
        '@UIApplicationDelegateAdaptor(AppDelegate.self) var delegate',
        'final class Host: UIHostingController<Root> {',
        'let image: NSImage',
        'NSPasteboard.general',
        'NSWorkspace.shared.open(url)',
        'NSApplication.shared',
        'struct Anchor: NSViewRepresentable {',
        'struct Host: NSViewControllerRepresentable {',
        'let view = NSHostingView(rootView: root)',
        'final class Host: NSHostingController<Root> {',
        '@NSApplicationDelegateAdaptor(AppDelegate.self) var delegate',
        'NSApp.terminate(nil)',
        'NSEvent.modifierFlags',
        'NSCursor.pointingHand.push()',
        'let menu = NSMenu()',
        'let alert = NSAlert()',
        'let path = NSBezierPath(rect: rect)',
        'let panel = NSOpenPanel()',
        'let panel = NSSavePanel()',
        'let view = NSTextView()',
        'let field = NSTextField()',
        'let button = NSButton()',
        'let toolbar = NSToolbar()',
        'final class Host: NSResponder {',
        'Color(uiColor: color)',
        'Image(nsImage: image)',
        'Color( uiColor : color)',
        'BGTaskScheduler.shared',
        'BGContinuedProcessingTaskRequest(',
        # The AppKit types that the deny list of iteration 1 let through (the review of iteration 2).
        'let scroll = NSScrollView()',
        'let table = NSTableView()',
        'let collection = NSCollectionView()',
        'let stack = NSStackView()',
        'let rep = NSBitmapImageRep(data: data)',
        'let context = NSGraphicsContext.current',
        'let appearance = NSAppearance.currentDrawing()',
        'let service = NSSharingService(named: .composeEmail)',
        'let effect = NSVisualEffectView()',
        'let popover = NSPopover()',
        'let panel = NSPanel()',
        'let slider = NSSlider()',
        'let control: NSControl',
        'let document = NSDocument()',
        'let bar = NSStatusBar.system',
        'let area = NSTrackingArea(rect: rect, options: [], owner: nil)',
        'NSAnimationContext.runAnimationGroup { _ in }',
        'let touchBar = NSTouchBar()',
        'let split = NSSplitView()',
        'let attachment = NSTextAttachment()',
        # A Foundation name is allowed whole: a longer name that begins with it is another type.
        'let asset = NSDataAsset(name: "a")',
        'let context = NSStringDrawingContext()',
        'let range: NSRangeSpecifier',
        # Not allowed here either: `no_nslock` bans the type, and a shared module has no use for it.
        'let lock = NSLock()',
    ]
    MUST_NOT_MATCH = [
        'UITestAutomation.prepare()',
        'UITestStubURLProtocol.configure(replay: replay)',
        '@UIBindable var store = store',
        'let item: UIBinding<Item?>',
        'let cache = NSCache<NSString, NSData>()',
        'let text = NSAttributedString(string: "a")',
        'let match: NSTextCheckingResult',
        'let range = NSRange(location: 0, length: 1)',
        'let predicate = NSPredicate(format: "a")',
        'let number = NSNumber(value: 1)',
        'func makeUIView(context: Context)',
        'func updateUIViewController(_ controller: Controller, context: Context)',
        'let image: PlatformImage',
        'Color(platformColor: color)',
        'Image(platformImage: image)',
        'Color(system: .gray5)',
        'let timeUI = 1',
        'let data = NSData()',
        'let error = NSError(domain: NSCocoaErrorDomain, code: 1)',
        'let detector = try NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)',
        'let key: NSAttributedString.Key = .font',
        'final class Handler: NSObject, URLSessionDelegate {',
        'let observer: NSObjectProtocol',
        'let file = NSFileCoordinator()',
        'NSHomeDirectory()',
    ]

    def test_the_regex_compiles(self):
        self.assertIsNotNone(regex())

    def test_every_allowed_name_is_let_through_and_a_longer_name_that_begins_with_it_is_not(self):
        pattern = regex()
        self.assertGreaterEqual(len(allowed_names()), 20)
        for name in allowed_names():
            with self.subTest(name=name):
                self.assertIsNone(pattern.search(f'let value: {name}'))
                self.assertIsNone(pattern.search(f'{name}.shared'))
                self.assertIsNotNone(pattern.search(f'let value: {name}Appkit'))

    def test_samples_that_name_a_platform_type_match(self):
        pattern = regex()
        for sample in self.MUST_MATCH:
            with self.subTest(sample=sample):
                self.assertIsNotNone(pattern.search(sample))

    def test_samples_of_the_neutral_vocabulary_and_foundation_do_not_match(self):
        pattern = regex()
        for sample in self.MUST_NOT_MATCH:
            with self.subTest(sample=sample):
                self.assertIsNone(pattern.search(sample))

    def test_comments_doc_comments_and_strings_are_not_scanned(self):
        self.assertEqual(sorted(match_kinds()), ['comment', 'doccomment', 'string'])

    def test_the_severity_is_error(self):
        self.assertIn('    severity: error', rule_block())


@unittest.skipUnless(shutil.which('xcrun'), 'xcrun is not installed')
class SdkTests(unittest.TestCase):
    """The rule against the macOS SDK's own AppKit symbol graph, read as the public API guard reads it."""

    @classmethod
    def setUpClass(cls):
        macos = public_api_check.PLATFORMS['macos']
        cls.directory = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.directory.cleanup)
        sdk = public_api_check.subprocess.run(
            ['xcrun', '--sdk', macos.sdk, '--show-sdk-path'], capture_output=True, text=True, check=True
        ).stdout.strip()
        output = Path(cls.directory.name)
        reason = public_api_check.extract(
            public_api_check.extract_command('AppKit', macos.target, sdk, output), output, 'AppKit'
        )
        assert reason is None, reason
        graph = public_api_check.Graph.read(output)
        cls.names = {
            symbol['pathComponents'][0] for identifier, symbol in graph.symbols.items()
            if not graph.extension_files[identifier] and re.match(r'NS[A-Z]', symbol['pathComponents'][0])
        }

    def test_the_sdk_graph_was_read(self):
        self.assertGreater(len(self.names), 300)
        self.assertIn('NSScrollView', self.names)

    def test_no_allowed_name_is_an_appkit_name(self):
        self.assertEqual(sorted(set(allowed_names()) & self.names), [])

    def test_every_appkit_name_is_banned(self):
        pattern = regex()
        self.assertEqual(sorted(name for name in self.names if not pattern.search(name)), [])


class AllowListTests(unittest.TestCase):
    def test_there_are_seven_entries(self):
        self.assertEqual(len(excluded()), 7)

    def test_every_entry_compiles_and_names_a_path_that_exists(self):
        for entry in excluded():
            with self.subTest(entry=entry):
                re.compile(entry)
                for literal in self.literals(entry):
                    found = (ROOT / literal).exists() or (ROOT / 'AppPackage' / literal).exists()
                    self.assertTrue(found or list(ROOT.glob(literal)), literal)

    @staticmethod
    def literals(entry):
        """The literal paths an entry names: the `.*/` prefix and the `/.*` suffix removed, `\\.` undone, the one
        alternation expanded; a `Platform` entry is checked by a glob over the module directories."""
        if 'Platform/' in entry:
            return ['AppPackage/Sources/*/Platform']
        path = entry.removeprefix('.*/').removesuffix('/.*').removesuffix('$').replace('\\.', '.')
        alternation = re.search(r'\(\?:([^)]*)\)', path)
        if alternation:
            return [path[:alternation.start()] + option + path[alternation.end():]
                    for option in alternation.group(1).split('|')]
        return [path]

    def test_platform_directories_are_allowed_and_look_alikes_are_not(self):
        platform = next(entry for entry in excluded() if 'Platform/' in entry)
        pattern = re.compile(platform)
        self.assertTrue(pattern.search('/r/AppPackage/Sources/AppTools/Platform/PlatformImage.swift'))
        self.assertTrue(pattern.search('/r/AppPackage/Sources/AppFeature/UITestSupport/Platform/X.swift'))
        self.assertFalse(pattern.search('/r/AppPackage/Sources/AppTools/PlatformImage.swift'))
        self.assertFalse(pattern.search('/r/AppPackage/Sources/AppTools/Extensions.swift'))

    def test_the_shell_tests_and_test_only_modules_are_allowed(self):
        patterns = [re.compile(entry) for entry in excluded()]
        for path in ('/r/App/EhPandaApp.swift', '/r/App/AppDelegate.swift',
                     '/r/ShareExtension/ShareViewController.swift',
                     '/r/AppPackage/Tests/AppToolsTests/PlatformColorTests.swift',
                     '/r/EhPandaUITests/SomeTests.swift', '/r/AppPackage/Sources/VisualSnapshotSupport/A.swift',
                     '/r/AppPackage/Sources/CatalogTextSupport/A.swift',
                     '/r/AppPackage/Sources/TestingSupport/A.swift'):
            with self.subTest(path=path):
                self.assertTrue(any(pattern.search(path) for pattern in patterns))
        for path in ('/r/AppPackage/Sources/AppTools/Extensions.swift', '/r/AppPackage/Sources/GalleryFeature/A.swift'):
            with self.subTest(path=path):
                self.assertFalse(any(pattern.search(path) for pattern in patterns))


if __name__ == '__main__':
    unittest.main()
