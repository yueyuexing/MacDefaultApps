import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct AddSheet: View {
    @ObservedObject var m: Manager
    @State private var text = ""
    var body: some View {
        let parsed = Formats.parse(text)
        VStack(alignment: .leading, spacing: 16) {
            Text("添加并勾选文件后缀").font(.title2.bold())
            Text("可以粘贴多个后缀，用空格或逗号分开。重复的类型会自动合并。").foregroundStyle(.secondary)
            TextField("例如 .py, .js, .txt, .log", text: $text).textFieldStyle(.roundedBorder).controlSize(
                .large)
            if !parsed.bad.isEmpty {
                Text("请检查后缀  " + parsed.bad.joined(separator: "、")).foregroundStyle(.orange).lineLimit(3)
            } else {
                Text("这里只会更新工具列表，之后仍需选择应用并确认。").font(.callout).foregroundStyle(.secondary)
            }
            HStack {
                Spacer()
                Button("取消") { m.panel = nil }.keyboardShortcut(.cancelAction)
                Button("添加并勾选") { m.add(parsed.good) }.keyboardShortcut(.defaultAction).disabled(
                    parsed.good.isEmpty || !parsed.bad.isEmpty)
            }.controlSize(.large)
        }.padding(24).frame(width: 485)
    }
}

struct Chooser: View {
    @ObservedObject var m: Manager
    @State var text = ""
    @State var error = ""
    @State var hover: URL?
    func pick(_ url: URL) {
        if m.service.present(url) { m.stage(url) } else { error = "应用不可用，请重新选择。" }
    }
    func browse() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "选择应用"
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { pick(url) }
    }
    func list(_ title: String, _ urls: [URL]) -> some View {
        Group {
            if !urls.isEmpty {
                Text(title).font(.callout.weight(.semibold)).foregroundStyle(.secondary).padding(.top, 10)
                    .padding(.bottom, 4).padding(.leading, 10)
                ForEach(urls, id: \.self) { url in
                    Button {
                        pick(url)
                    } label: {
                        HStack {
                            AppLabel(app: url, size: 30)
                            Spacer()
                            Text("选用").font(.callout).foregroundStyle(Color.accentColor)
                        }.padding(.horizontal, 10).frame(height: 43)
                            .background(
                                hover == url ? Color.accentColor.opacity(0.12) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 7)
                            )
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).onHover { isOver in
                        if isOver { hover = url } else if hover == url { hover = nil }
                    }
                }
            }
        }
    }
    var body: some View {
        let term = normalized(text)
        let filtered = m.apps.filter { url in
            let name = appName(url)
            return term.isEmpty
                || normalized(name + url.lastPathComponent + (name == "Visual Studio Code" ? " vscode" : ""))
                    .contains(term)
        }
        let matching = filtered.filter { url in
            m.handlers.values.allSatisfy { $0.contains(url.standardizedFileURL.path) }
        }
        let rest = filtered.filter { !matching.contains($0) }
        return VStack(alignment: .leading, spacing: 12) {
            Text("为 \(m.checked.count) 种文件选择应用").font(.title2.bold())
            Text(m.selection.map(\.label).joined(separator: "   ")).foregroundStyle(.secondary).font(
                .system(.callout, design: .monospaced)
            ).lineLimit(2)
            SearchBox(text: $text, hint: "查找应用，例如 VS Code 或 WPS")
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    list("支持所选类型", matching)
                    list(matching.isEmpty ? "已安装的应用" : "其他应用", rest)
                }.padding(.horizontal, 8).padding(.bottom, 8)
            }.frame(height: 310)
                .background(Color.page, in: RoundedRectangle(cornerRadius: 10))
                .overlay { if filtered.isEmpty { Text("没有找到应用，可从访达选择。").foregroundStyle(.secondary) } }
            Text(error.isEmpty ? "选用后会先加入待更改列表。未列为支持的应用可能无法打开对应文件。" : error)
                .foregroundStyle(error.isEmpty ? Color.secondary : .orange).font(.callout)
            HStack {
                Button("从访达选择…") { browse() }
                Spacer()
                Button("取消") { m.panel = nil }.keyboardShortcut(.cancelAction)
            }.controlSize(.large)
        }.padding(23).frame(width: 540)
    }
}

struct Review: View {
    @ObservedObject var m: Manager
    var heading: String {
        if m.finished { return "完成 \(m.results.filter(\.ok).count) / \(m.reviewing.count) 项" }
        if m.busy { return "正在处理 \(m.results.count+1) / \(m.reviewing.count) 项" }
        return m.restoring ? "恢复上次更改" : "预览更改"
    }
    var message: String {
        if m.finished { return "结果已与系统核对。未完成的更改可以稍后重试。" }
        if m.busy { return "请在 macOS 提示中确认当前类型  " + m.active }
        if m.restoring { return "仅恢复仍由上次设置的应用打开、且原应用可用的类型。" }
        return "同一行的后缀会一起更改。macOS 可能会为每种类型单独请求确认。"
    }
    func line(_ step: Change) -> some View {
        let result = m.results.first { $0.id == step.id }
        let noClaim = !NSWorkspace.shared.urlsForApplications(toOpen: step.item.kind).contains(where: {
            same($0, step.target)
        })
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 12) {
                Text(step.item.label).font(.system(.callout, design: .monospaced).weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true).frame(width: 150, alignment: .leading)
                AppLabel(app: step.item.current).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                AppLabel(app: step.target).frame(maxWidth: .infinity, alignment: .leading)
            }
            if let result {
                Label(
                    result.message,
                    systemImage: result.ok ? "checkmark.circle.fill" : "exclamationmark.circle"
                )
                .font(.callout).foregroundStyle(result.ok ? Color.green : .orange)
            } else if m.finished {
                Text("已跳过").font(.callout).foregroundStyle(.secondary)
            } else if m.busy && m.active == step.item.label {
                Text("正在等待系统确认…").font(.callout).foregroundStyle(Color.accentColor)
            } else {
                if noClaim { Text("目标应用未声明支持此类型，请确认它能正常打开。").font(.caption).foregroundStyle(.orange) }
                if step.item.current == nil {
                    Text("没有原默认应用，之后无法自动恢复。").font(.caption).foregroundStyle(.orange)
                }
                if step.item.suffixes.contains("html") {
                    Text("网页文件可能与默认浏览器关联。").font(.caption).foregroundStyle(.orange)
                }
            }
        }.padding(.vertical, 11).padding(.horizontal, 14)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(heading).font(.title2.bold())
            Text(message).foregroundStyle(.secondary).lineLimit(3)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(m.reviewing) { step in
                        line(step)
                        if step.id != m.reviewing.last?.id { Divider().padding(.horizontal, 12) }
                    }
                }
            }.frame(height: min(335, CGFloat(m.reviewing.count) * 79 + 15))
                .background(Color.page, in: RoundedRectangle(cornerRadius: 10))
            if m.busy {
                ProgressView(value: Double(m.results.count), total: Double(max(m.reviewing.count, 1)))
            } else if !m.finished && !m.restoring {
                Text("工具只保留最近一批成功更改的恢复记录。").font(.callout).foregroundStyle(.secondary)
            }
            HStack {
                Spacer()
                if m.busy {
                    Button(m.cancelRest ? "当前项完成后停止" : "停止后续更改") { m.cancelRest = true }.disabled(
                        m.cancelRest)
                } else if m.finished {
                    Button("完成") { m.panel = nil }.keyboardShortcut(.defaultAction)
                } else {
                    Button("返回") { m.panel = nil }.keyboardShortcut(.cancelAction)
                    Button(m.restoring ? "恢复 \(m.reviewing.count) 项" : "应用 \(m.reviewing.count) 项更改") {
                        Task { await m.apply() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }.controlSize(.large)
        }.padding(24).frame(width: 625).interactiveDismissDisabled(m.busy)
    }
}
