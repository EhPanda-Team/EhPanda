"""The `uikit_boundary` SwiftLint rule: what its regex catches, what it leaves alone, and that its allow-list names
paths that exist. The rule block is read from `.swiftlint.yml` with a small line parser, so no YAML library is needed."""
from pathlib import Path
import re
import unittest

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
    ]
    MUST_NOT_MATCH = [
        'UITestAutomation.prepare()',
        'UITestStubURLProtocol.configure(replay: replay)',
        '@UIBindable var store = store',
        'let item: UIBinding<Item?>',
        'let lock = NSLock()',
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
    ]

    def test_the_regex_compiles(self):
        self.assertIsNotNone(regex())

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
        for path in ('/r/App/EhPandaApp.swift', '/r/App/AppDelegate.swift', '/r/ShareExtension/ShareViewController.swift',
                     '/r/AppPackage/Tests/AppToolsTests/PlatformColorTests.swift',
                     '/r/EhPandaUITests/SomeTests.swift', '/r/AppPackage/Sources/VisualSnapshotSupport/A.swift',
                     '/r/AppPackage/Sources/CatalogTextSupport/A.swift', '/r/AppPackage/Sources/TestingSupport/A.swift'):
            with self.subTest(path=path):
                self.assertTrue(any(pattern.search(path) for pattern in patterns))
        for path in ('/r/AppPackage/Sources/AppTools/Extensions.swift', '/r/AppPackage/Sources/GalleryFeature/A.swift'):
            with self.subTest(path=path):
                self.assertFalse(any(pattern.search(path) for pattern in patterns))


if __name__ == '__main__':
    unittest.main()
