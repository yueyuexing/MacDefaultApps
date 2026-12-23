import Foundation
import UniformTypeIdentifiers

private final class Fake: Associations {
    var current: [String: URL] = [:]
    var missing = Set<URL>()
    var failures = [String: Int]()
    var silent = Set<String>()
    var calls = [String]()
    var afterSet: (@MainActor () -> Void)?
    func lookup(_ type: UTType) -> URL? { current[type.identifier] }
    func present(_ url: URL) -> Bool { !missing.contains(url) }
    func set(_ url: URL, for type: UTType) async throws {
        let id = type.identifier
        calls.append(id)
        if let code = failures[id] { throw NSError(domain: "test", code: code) }
        if !silent.contains(id) { current[id] = url }
        if let afterSet { await afterSet() }
    }
}

@main
@MainActor
private struct Tests {
    static var count = 0
    static func check(_ ok: @autoclosure () -> Bool, _ reason: String, line: Int = #line) {
        count += 1
        if !ok() {
            print("FAIL \(line) \(reason)")
            failed += 1
        }
    }
    static var failed = 0
    static func main() async {
        let suite = "isolated.test.defaults.\(UUID().uuidString)"
        let prefs = UserDefaults(suiteName: suite)!
        defer { prefs.removePersistentDomain(forName: suite) }
        let service = Fake()
        let original = URL(fileURLWithPath: "/simulation/Reader.app")
        let editor = URL(fileURLWithPath: "/simulation/Visual Studio Code.app")
        let third = URL(fileURLWithPath: "/simulation/Other.app")
        func id(_ ext: String) -> String { UTType(filenameExtension: ext)!.identifier }
        let md = id("md")
        let txt = id("txt")
        let py = id("py")
        let log = id("log")
        let pdf = id("pdf")
        let start = [md: editor, txt: original, py: original, log: original, pdf: original]
        service.current = start
        let m = Manager(service: service, prefs: prefs)
        check(m.checked.isEmpty && m.draft.isEmpty && m.history.isEmpty, "initial state")
        check(Set(m.items.map(\.id)).count == m.items.count, "unique UTIs")
        for pair in [["markdown", "md"], ["yaml", "yml"], ["jpeg", "jpg"]] {
            let rows = m.items.filter { !Set($0.suffixes).isDisjoint(with: pair) }
            // Available UTIs depend on the applications installed on the host.
            check(
                Set(rows.map(\.id)) == Set(pair.map(id))
                    && Set(rows.flatMap(\.suffixes)).isSuperset(of: pair), "aliases \(pair)")
        }
        m.query = "Visual Studio Code"
        check(m.visible.map(\.id) == [md], "search multi-word app name")
        check(Formats.parse(".app").good.isEmpty, "application bundle excluded")
        m.query = "vscode"
        check(m.visible.map(\.id) == [md], "search by current app")
        m.query = ".PY，.txt；log md MD"
        check(Set(m.visible.map(\.id)) == [py, txt, log, md], "multi-extension search")
        m.checked = Set(m.visible.map(\.id))
        m.changeSection("已勾选")
        check(m.query.isEmpty && m.visible.count == 4, "selection persists across group switch")
        m.stage(editor)
        check(m.checked.isEmpty && m.section == "待更改", "staged selection cleared")
        check(Set(m.pending.map(\.id)) == [py, txt, log] && m.draft[md] == nil, "skip same destination")
        m.checked = [py]
        m.stage(original)
        check(m.draft[py] == nil && m.pending.count == 2, "unstage by choosing initial app")
        m.checked = [py]
        m.stage(third)
        check(m.pending.count == 3 && m.draft[py] == third, "multiple groups and different apps")
        await m.apply()
        check(service.calls.isEmpty && service.current == start, "no write without preview")
        m.showReview()
        check(service.calls.isEmpty && m.reviewing.count == 3 && m.panel == .review, "preview is read only")
        m.panel = nil
        await m.apply()
        check(service.calls.isEmpty, "dismissing preview is safe")
        m.showReview()
        await m.apply()
        check(m.finished && !m.busy && m.results.count == 3 && m.results.allSatisfy(\.ok), "batch success")
        check(service.calls.count == 3 && Set(service.calls) == [txt, log, py], "one call per changed UTI")
        check(
            service.current[txt] == editor && service.current[log] == editor && service.current[py] == third
                && service.current[md] == editor, "correct final values")
        check(m.history.count == 3 && m.pending.isEmpty && m.draft.isEmpty, "history and pending after batch")
        await m.apply()
        check(service.calls.count == 3, "no repeated apply")

        let r = Manager(service: service, prefs: prefs)
        check(r.recoverable.count == 3, "history survives fresh manager")
        service.current[log] = third
        r.showReview(undo: true)
        check(Set(r.reviewing.map(\.id)) == [txt, py], "skip external changes before undo")
        service.failures[py] = NSUserCancelledError
        await r.apply()
        check(
            service.current[log] == third && service.current[txt] == original && service.current[py] == third,
            "partial undo preserves unrelated and rejected changes")
        check(r.history.count == 2 && r.recoverable.map(\.id) == [py], "partial undo history")
        service.failures.removeAll()
        r.showReview(undo: true)
        await r.apply()
        check(r.recoverable.isEmpty && service.current[py] == original, "undo retry")
        let n = service.calls.count
        r.panel = nil
        r.showReview(undo: true)
        await r.apply()
        check(service.calls.count == n && r.panel == nil, "repeated restore is inert")

        service.current = start
        service.calls = []
        r.checked = [md, txt, log, py, pdf]
        r.stage(editor)
        r.showReview()
        service.current[txt] = third
        service.current[log] = editor
        service.failures[py] = -128
        service.silent.insert(pdf)
        await r.apply()
        check(
            r.results.count == 4 && !r.results.contains(where: \.ok),
            "declines and drift produce no successes")
        check(
            Set(service.calls) == [py, pdf] && service.calls.count == 2, "skip external changes after preview"
        )
        check(service.current[txt] == third && service.current[log] == editor, "external changes untouched")
        check(Set(r.pending.map(\.id)) == [txt, py, pdf], "keep only retryable changes")
        check(r.results.first { $0.id == py }?.message == "已取消", "cancel message")
        check(r.results.first { $0.id == pdf }?.ok == false, "read back a silent rejection")
        service.silent.removeAll()
        service.failures.removeAll()
        service.calls = []
        r.showReview()
        service.missing = [editor]
        await r.apply()
        check(
            service.calls.isEmpty && r.results.count == 3 && r.results.allSatisfy { !$0.ok },
            "missing app rejected")
        service.missing = []
        service.afterSet = { [weak r] in r?.cancelRest = true }
        r.showReview()
        await r.apply()
        check(service.calls.count == 1 && r.results.count == 1 && r.results[0].ok, "stop after first request")
        check(
            r.pending.count == 2 && r.history.count == 1 && r.recoverable.count == 1,
            "partial success remains reversible")
        service.afterSet = nil
        if let old = r.history.first?.before {
            service.missing = [old]
            check(r.recoverable.isEmpty, "missing original app excluded")
            service.missing = []
        }

        let p = Formats.parse("*.MD, .PY，md；.json、yaml .bad.xyz /path")
        check(p.good == ["md", "py", "json", "yaml"], "normalize extensions \(p.good)")
        check(Set(p.bad) == [".bad.xyz", "/path"], "reject invalid paths and dotted names \(p.bad)")
        let ext = "batchsimtestext"
        let k = id(ext)
        r.draft = [:]
        r.checked = []
        r.add([ext, "md", "md"])
        check(r.others == [ext] && r.checked == [k, md], "custom type and deduplicated aliases")
        r.stage(editor)
        r.showReview()
        await r.apply()
        check(
            r.history.count == 1 && r.history.first?.before == nil && r.recoverable.isEmpty,
            "no nonexistent restore target")
        let last = Manager(service: service, prefs: prefs)
        check(
            last.others == [ext] && last.history.count == 1 && last.recoverable.isEmpty,
            "custom extension persisted in isolated suite")
        print("Simulated association tests: \(count-failed)/\(count) passed")
        if failed != 0 { exit(1) }
    }
}
