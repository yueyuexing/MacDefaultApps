import AppKit
import SwiftUI
import UniformTypeIdentifiers

extension Color {
    static let page = Color(nsColor: .textBackgroundColor)
    static let panelBG = Color(nsColor: .windowBackgroundColor)
    static let line = Color(nsColor: .separatorColor)
    static let ink = Color(nsColor: .labelColor)
}
func tone(_ group: String) -> Color {
    switch group {
    case "代码与脚本": return .indigo
    case "数据与配置": return .teal
    case "图片与设计": return .purple
    case "音频": return .pink
    case "视频": return .orange
    case "压缩包": return .brown
    case "电子书": return .orange
    case "办公文档": return .cyan
    default: return .blue
    }
}

struct AppLabel: View {
    let app: URL?
    var size: CGFloat = 24
    var body: some View {
        HStack(spacing: 7) {
            if let app {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.path))
                    .resizable().frame(width: size, height: size)
            } else {
                Image(systemName: "square.dashed").font(.system(size: 16)).foregroundStyle(.tertiary).frame(
                    width: size, height: size)
            }
            Text(appName(app)).lineLimit(1).truncationMode(.middle)
        }.help(app?.path ?? "系统未指定默认应用")
    }
}
struct SearchBox: View {
    @Binding var text: String
    let hint: String
    @FocusState var focus: Bool
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(hint, text: $text).textFieldStyle(.plain).focused($focus)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }.buttonStyle(.plain)
            }
        }.padding(.horizontal, 10).frame(height: 32)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
            .overlay(
                RoundedRectangle(cornerRadius: 9).stroke(
                    focus ? Color.accentColor.opacity(0.6) : .line.opacity(0.35), lineWidth: focus ? 2 : 1))
    }
}

struct Sidebar: View {
    @ObservedObject var m: Manager
    func entry(_ title: String, _ icon: String, _ count: Int) -> some View {
        let on = m.section == title
        return Button {
            m.changeSection(title)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon).symbolRenderingMode(.hierarchical)
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(
                        on ? Color.white : Color.accentColor
                    )
                    .frame(width: 21)
                Text(title).fontWeight(on ? .semibold : .regular)
                Spacer(minLength: 4)
                Text(String(count)).font(.callout).monospacedDigit().foregroundStyle(
                    on ? .white.opacity(0.9) : Color.secondary)
            }.padding(.horizontal, 10).frame(height: 33).foregroundStyle(on ? .white : Color.ink)
                .background(on ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    entry("全部类型", "square.grid.2x2", m.items.count)
                    entry("已勾选", "checkmark.circle", m.checked.count)
                    entry("待更改", "arrow.triangle.2.circlepath", m.draft.count)
                    Text("分类").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .padding(.leading, 12).padding(.top, 18).padding(.bottom, 4)
                    ForEach(typeGroups, id: \.title) { group in
                        entry(group.title, group.symbol, m.items.filter { $0.group == group.title }.count)
                    }
                    if m.items.contains(where: { $0.group == "自定义" }) {
                        entry("自定义", "plus.square.on.square", m.items.filter { $0.group == "自定义" }.count)
                    }
                }.padding(.horizontal, 10).padding(.vertical, 14)
            }
            Divider()
            Button {
                m.panel = .add
            } label: {
                Label("添加文件后缀", systemImage: "plus.circle").frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20).frame(height: 54).contentShape(Rectangle())
            }.buttonStyle(.plain).foregroundStyle(Color.accentColor)
        }.frame(width: 184).background(Color.panelBG)
    }
}

struct FormatRow: View {
    let item: Format
    let selected: Bool
    let dest: URL?
    let toggle: () -> Void
    let remove: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Button(action: toggle) {
                HStack(spacing: 0) {
                    Image(systemName: selected ? "checkmark.square.fill" : "square")
                        .font(.system(size: 16, weight: .medium)).foregroundStyle(
                            selected ? Color.accentColor : Color.secondary.opacity(0.7)
                        )
                        .frame(width: 32, alignment: .leading)
                    Image(systemName: item.symbol).foregroundStyle(tone(item.group))
                        .font(.system(size: 15, weight: .medium))
                        .frame(width: 32, height: 34).background(
                            tone(item.group).opacity(0.10), in: RoundedRectangle(cornerRadius: 7))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.label).font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                        Text(item.title).font(.system(size: 11.5)).lineLimit(1).foregroundStyle(.secondary)
                    }.padding(.leading, 10).padding(.trailing, 6).frame(
                        minWidth: 150, maxWidth: .infinity, alignment: .leading
                    )
                    .help(item.label + "  " + item.title)
                    AppLabel(app: item.current).frame(width: 193, alignment: .leading).padding(.trailing, 5)
                    Group {
                        if let dest {
                            AppLabel(app: dest).foregroundStyle(Color.accentColor)
                        } else {
                            Text("保持不变").font(.callout).foregroundStyle(.secondary.opacity(0.72))
                        }
                    }.frame(width: 165, alignment: .leading)
                }.frame(height: 56).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel(
                (selected ? "取消勾选 " : "勾选 ") + item.label + " " + item.title)
            if dest != nil {
                Button(action: remove) { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain).frame(width: 24).help("取消这项更改")
            } else {
                Color.clear.frame(width: 24, height: 1)
            }
        }.padding(.horizontal, 22)
            .background(selected ? Color.accentColor.opacity(0.09) : Color.clear)
            .overlay(alignment: .bottom) { Divider().opacity(0.55).padding(.leading, 54) }
    }
}

struct WorkspaceView: View {
    @ObservedObject var m: Manager
    @State var clearPrompt = false
    var body: some View {
        HStack(spacing: 0) {
            Sidebar(m: m)
            Divider()
            VStack(spacing: 0) {
                header
                let files = m.visible
                tableHeader(files)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(files) { item in
                            FormatRow(
                                item: item, selected: m.checked.contains(item.id), dest: m.draft[item.id]
                            ) {
                                m.notice = ""
                                if m.checked.contains(item.id) {
                                    m.checked.remove(item.id)
                                } else {
                                    m.checked.insert(item.id)
                                }
                            } remove: {
                                m.draft[item.id] = nil
                                m.notice = ""
                            }
                        }
                    }
                }.id(m.section + "|" + m.query).overlay {
                    if files.isEmpty {
                        ContentUnavailableView(
                            m.query.isEmpty ? (m.section == "已勾选" ? "尚未勾选文件类型" : "没有待更改的项目") : "没有匹配的类型",
                            systemImage: "list.bullet.rectangle",
                            description: Text(m.query.isEmpty ? "从左侧选择分类，再勾选要设置的文件类型。" : "试试其他关键词，或从左下角添加后缀。")
                        )
                    }
                }
                Divider()
                footer
            }.background(Color.page)
        }.frame(minWidth: 920, minHeight: 605)
            .toolbar {
                ToolbarItemGroup {
                    Button {
                        m.reload()
                        m.notice = "已刷新当前默认应用。"
                    } label: {
                        Label("刷新", systemImage: "arrow.clockwise")
                    }.keyboardShortcut("r").help("刷新当前默认应用")
                    Button {
                        m.showReview(undo: true)
                    } label: {
                        Label("恢复上次更改", systemImage: "arrow.uturn.backward")
                    }
                    .disabled(m.history.isEmpty).help("预览并恢复上一次成功更改前的默认应用")
                }
            }
            .sheet(item: $m.panel) { sheet in
                switch sheet {
                case .add: AddSheet(m: m)
                case .choose: Chooser(m: m)
                case .review: Review(m: m)
                }
            }
            .alert("清空待更改的项目？", isPresented: $clearPrompt) {
                Button("取消", role: .cancel) {}
                Button("清空", role: .destructive) {
                    m.draft.removeAll()
                    m.notice = ""
                }
            } message: {
                Text("只会清空这次的选择，当前系统设置将保持不变。")
            }
    }
    var header: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text(m.section).font(.system(size: 22, weight: .bold))
                Text(m.section == "待更改" ? "在预览中确认后，才会更改系统设置。" : "勾选文件类型后，为它们统一选择一个应用。").font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            SearchBox(text: $m.query, hint: "搜索后缀、类型或应用").frame(width: 236)
        }.padding(.horizontal, 22).padding(.vertical, 18)
    }
    func tableHeader(_ files: [Format]) -> some View {
        let keys = Set(files.map(\.id))
        let all = !keys.isEmpty && keys.isSubset(of: m.checked)
        let some = !keys.isDisjoint(with: m.checked)
        return HStack(spacing: 0) {
            Button {
                m.notice = ""
                if all { m.checked.subtract(keys) } else { m.checked.formUnion(keys) }
            } label: {
                HStack(spacing: 0) {
                    Image(systemName: all ? "checkmark.square.fill" : some ? "minus.square.fill" : "square")
                        .font(.system(size: 16, weight: .medium)).foregroundStyle(
                            some ? Color.accentColor : Color.secondary
                        )
                        .frame(width: 32, alignment: .leading)
                    Text(all ? "取消全选" : "全选").fontWeight(.semibold).foregroundStyle(Color.accentColor)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(files.isEmpty).help("只选择当前列表中显示的类型")
            Text("文件类型（\(files.count)）").padding(.leading, 14).frame(maxWidth: .infinity, alignment: .leading)
            Text("当前默认应用").frame(width: 198, alignment: .leading)
            Text("更改为").frame(width: 189, alignment: .leading)
        }.font(.callout).foregroundStyle(.secondary).frame(height: 36).padding(.horizontal, 22)
            .background(Color.primary.opacity(0.035)).overlay(alignment: .bottom) { Divider() }
    }
    var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("已勾选 \(m.checked.count) 种").monospacedDigit().fontWeight(.medium)
                if !m.checked.isEmpty {
                    Button("取消勾选") {
                        m.checked.removeAll()
                        m.notice = ""
                    }.buttonStyle(.link)
                }
                Button("选择应用…") { m.choose() }.controlSize(.large)
                    .buttonStyle(.borderedProminent).disabled(m.checked.isEmpty)
                Spacer(minLength: 5)
                if !m.draft.isEmpty {
                    Button("清空待更改") { clearPrompt = true }.buttonStyle(.link)
                }
                Button("预览更改（\(m.draft.count)）") { m.showReview() }
                    .controlSize(.large).buttonStyle(.borderedProminent).disabled(m.draft.isEmpty)
            }
            Label(m.notice.isEmpty ? "同一行的后缀共用默认应用。macOS 可能会逐项请求确认。" : m.notice, systemImage: "info.circle")
                .font(.callout).foregroundStyle(.secondary).lineLimit(2)
        }.padding(.horizontal, 22).padding(.vertical, 15).background(Color.panelBG.opacity(0.68))
    }
}
