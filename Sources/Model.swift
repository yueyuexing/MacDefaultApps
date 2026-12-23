import SwiftUI
import UniformTypeIdentifiers

enum Panel: String, Identifiable {
    case add, choose, review
    var id: String { rawValue }
}

@MainActor final class Manager: ObservableObject {
    let service: Associations
    let prefs: UserDefaults
    @Published var items: [Format] = []
    @Published var section = "全部类型"
    @Published var query = ""
    @Published var checked = Set<String>()
    @Published var draft = [String: URL]()
    @Published var history = [Record]()
    @Published var notice = ""
    @Published var panel: Panel?
    @Published var reviewing = [Change]()
    @Published var restoring = false
    @Published var results = [Outcome]()
    @Published var active = ""
    @Published var cancelRest = false
    @Published var finished = false
    @Published var busy = false
    var others: [String]
    var apps: [URL] = []
    var handlers = [String: Set<String>]()
    init(service: Associations = MacAssociations(), prefs: UserDefaults = .standard) {
        self.service = service
        self.prefs = prefs
        others = prefs.stringArray(forKey: "ExtraExtensions") ?? []
        if let data = prefs.data(forKey: "LastChange"),
            let records = try? JSONDecoder().decode([Record].self, from: data)
        {
            history = records
        }
        reload()
    }
    var visible: [Format] {
        let parts = query.split(whereSeparator: { $0.isWhitespace || "，,；;、".contains($0) }).map {
            normalized(String($0))
        }.filter { !$0.isEmpty }
        let phrase = normalized(query)
        return items.filter { item in
            let eligible =
                section == "全部类型" || section == item.group || (section == "待更改" && draft[item.id] != nil)
                || (section == "已勾选" && checked.contains(item.id))
            guard eligible else { return false }
            guard !parts.isEmpty else { return true }
            if parts.count > 1 && parts.contains(where: { item.suffixes.contains($0) }) { return true }
            return item.searchText.contains(phrase)
                || (draft[item.id].map { normalized(appName($0)).contains(phrase) } ?? false)
        }
    }
    var selection: [Format] { items.filter { checked.contains($0.id) } }
    var pending: [Change] {
        items.compactMap { item -> Change? in
            guard let dest = draft[item.id], !same(item.current, dest) else { return nil }
            return Change(item: item, target: dest)
        }
    }
    var recoverable: [Change] {
        history.compactMap { entry -> Change? in
            guard let old = entry.before, service.present(old),
                let file = items.first(where: { $0.id == entry.id }),
                same(file.current, entry.after), !same(old, file.current)
            else { return nil }
            return Change(item: file, target: old)
        }
    }
    func reload() {
        items = Formats.build(extra: others, service: service)
        let ids = Set(items.map(\.id))
        checked.formIntersection(ids)
        draft = draft.filter { id, to in items.contains { $0.id == id && !same($0.current, to) } }
    }
    func changeSection(_ title: String) {
        section = title
        query = ""
        notice = ""
    }
    func add(_ values: [String]) {
        let all = Set(items.flatMap(\.suffixes))
        others += values.filter { !others.contains($0) && !all.contains($0) }
        prefs.set(others, forKey: "ExtraExtensions")
        reload()
        checked.formUnion(items.filter { !Set($0.suffixes).isDisjoint(with: values) }.map(\.id))
        changeSection("已勾选")
        panel = nil
    }
    func choose() {
        guard !selection.isEmpty else { return }
        let available = Formats.installed(for: selection)
        apps = available.all
        handlers = available.handlers
        panel = .choose
    }
    func stage(_ app: URL) {
        let chosen = selection
        var n = 0
        for item in chosen {
            if same(item.current, app) {
                draft[item.id] = nil
            } else {
                draft[item.id] = app
                n += 1
            }
        }
        checked.removeAll()
        if section == "已勾选" { section = draft.isEmpty ? "全部类型" : "待更改" }
        notice = n == 0 ? "所选类型当前已使用该应用。" : "已为 \(n) 种类型选好应用，可继续添加其他类型。"
        panel = nil
    }
    func showReview(undo: Bool = false) {
        reload()
        reviewing = undo ? recoverable : pending
        if reviewing.isEmpty {
            notice = undo ? "没有可恢复的类型。原应用可能已移除，或默认设置已经改变。" : "当前默认应用与选择相同，无需更改。"
            return
        }
        restoring = undo
        finished = false
        busy = false
        cancelRest = false
        results = []
        active = ""
        panel = .review
    }
    func saveHistory(_ records: [Record]) {
        history = records
        if let data = try? JSONEncoder().encode(records) { prefs.set(data, forKey: "LastChange") }
    }
    func apply() async {
        guard panel == .review, !busy, !finished, !reviewing.isEmpty else { return }
        busy = true
        var saved = [Record]()
        for step in reviewing {
            if cancelRest { break }
            active = step.item.label
            let type = step.item.kind
            let before = service.lookup(type)
            if same(before, step.target) {
                results.append(Outcome(change: step, ok: false, message: "已使用该应用"))
                draft[step.id] = nil
                continue
            }
            guard same(before, step.item.current) else {
                results.append(Outcome(change: step, ok: false, message: "默认应用已变化，请重新预览"))
                continue
            }
            guard service.present(step.target) else {
                results.append(Outcome(change: step, ok: false, message: "找不到所选应用"))
                continue
            }
            var feedback = "系统未更改此类型"
            do {
                try await service.set(step.target, for: type)
            } catch {
                let err = error as NSError
                feedback = err.code == NSUserCancelledError || err.code == -128 ? "已取消" : "系统未更改（\(err.code)）"
            }
            try? await Task.sleep(nanoseconds: 120_000_000)
            let success = same(service.lookup(type), step.target)
            if success {
                draft[step.id] = nil
                if restoring {
                    saveHistory(history.filter { $0.id != step.id })
                } else {
                    saved.append(Record(step))
                    saveHistory(saved)
                }
            }
            results.append(
                Outcome(change: step, ok: success, message: success ? (restoring ? "已恢复" : "已更改") : feedback))
        }
        active = ""
        busy = false
        finished = true
        reload()
        notice = "已核对系统设置，\(results.filter(\.ok).count) 种类型已\(restoring ? "恢复" : "更改")。"
        if section == "待更改" && draft.isEmpty { section = "全部类型" }
    }
}
