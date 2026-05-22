# #61 · EMAIL — 多账户聚合 + 端上 AI 摘要邮件客户端（Spark 买断替代）

> 打开就看到三个账户合并的智能收件箱 → AI 一键 3 句话摘要长邮件 → 点 Snooze 推到明早 → **AI 起草回复全程不上云**。$39.99 一次买断。

---

## 1. 产品定位

**一句话**：为厌恶 Spark Mail $7.99/月 / $199/年的重邮件用户，提供**一次买断、多账户聚合、端上 AI 摘要 / 回复、跟踪屏蔽**的 iOS / iPad / Mac 邮件客户端。

**与现有产品的差异**：
- **Spark Mail**（4.6★ / 82K / 最高 $199 年）：功能强但订阅过激；AI 走他们服务器
- **Apple Mail**：iOS 18 加了 AI 分类但仍缺多账户统一 Snooze / Send Later / 跟踪屏蔽
- **Gmail App**：仅 Gmail 账户
- **Outlook**：仅 MS 账户
- **Newton / Edison**：已死或收购转型

**核心承诺**：**多账户统一收件箱 + 端上 AI（Foundation Models）+ Snooze / Send Later + 跟踪屏蔽 + 买断 + 零云端副本**。

---

## 2. 市场数据

| 维度 | 数据 |
|---|---|
| 类比 ARR | Spark 推断 $20-30M（Readdle 整体 $50M+） |
| 美国可触达 | 1.5 亿 iPhone 用户；约 6000 万邮件重度用户 |
| 季节性峰 | 1 月（年度重置）、9 月（开学/新季度）、12 月（年底邮件清理） |
| Viral hook | "拒绝 $199/年看邮件"、"端上 AI 总结邮件" |
| 付费意愿 | 高（邮件是工作刚需，付费转化高） |
| 竞品空白 | 一次买断 + 端上 AI + 多账户 = **无完美替代** |

---

## 3. 用户旅程

### 3.1 早晨清理收件箱（< 5 分钟处理 50 封）

```
T+0s    打开 app，看到统一收件箱（Gmail + iCloud + Work Outlook 合并）
T+5s    AI 已自动分类：通讯 12 / 通知 23 / 推广 8 / 收据 5 / 其他 2
T+10s   切到「通讯」筛选
T+15s   长邮件点击 → 3 句话摘要在顶部显示
T+30s   滑动手势：左 Snooze（明早 9am）/ 右 Archive
T+5min  收件箱清零
```

### 3.2 AI 起草回复（< 30 秒）

```
T+0s   打开一封邮件，点「Reply with AI」
T+2s   选择语气：Short / Standard / Detailed
T+5s   Apple Foundation Models 端上生成 3 个回复草稿
T+10s  用户选一个，做小修改
T+25s  发送，原邮件自动 Archive
```

### 3.3 Send Later（< 10 秒）

```
T+0s   周日晚上写好周一早晨要发的邮件
T+5s   点「Send Later」，选「Mon 8am」
T+8s   邮件保存到本地 outbox
T+10s  关 app
（周一 8am）BGTaskScheduler 唤醒，自动发送，状态更新
```

### 3.4 跟踪像素屏蔽

```
打开邮件
- 邮件 HTML 解析时拦截远程 <img src> 链接
- 标记此邮件含 N 个 tracking pixel
- 用户在设置选"始终阻止 / 询问 / 允许"
```

---

## 4. 完整功能规格

### 4.1 多账户

- 支持类型：Gmail / iCloud / Outlook / Office 365 / Yahoo / 任意 IMAP / Exchange ActiveSync (EAS) / CalDAV
- 添加流程：OAuth (Gmail / O365) 或 IMAP/SMTP 手动配置
- 凭证存 Keychain（加密）
- 统一收件箱（按账户颜色区分）
- 每账户独立签名 / 默认账户 / 别名（aliases）

### 4.2 端上 AI（核心差异化）

- **摘要**：长邮件一键 3 句话
- **回复建议**：3 个语气档（短/中/长）
- **自动分类**：通讯 / 通知 / 推广 / 收据 / 旅行 / 社交 / 其他
- **重要邮件检测**：基于发件人 + 关键词 + 用户历史行为
- **拼写 / 语法**：写邮件时实时检查
- **多语言翻译**：长按邮件正文翻译
- **全部走 Apple Foundation Models (iOS 18.1+)，零云端副本**

### 4.3 Snooze（延后）

- 预设：1h 后 / 今晚 / 明早 / 这周末 / 下周一
- 自定义时间
- Snoozed 邮件移到独立文件夹，到时间自动回到收件箱
- 实现：本地通知 + BGTask + 邮件 IMAP move 操作

### 4.4 Send Later

- 预设：今晚 / 明早 8am / 下周一 8am
- 自定义时间
- 离线时排队，连网执行
- 邮件草稿存本地，发送前可编辑

### 4.5 智能手势（自定义）

- 左右滑各 2 档（短滑 / 长滑）
- 可选动作：Archive / Delete / Snooze / Mark Read / Star / Move to / Forward / Reply with AI

### 4.6 跟踪屏蔽

- HTML 邮件解析 `<img>` 标签
- 已知 tracking 域名（Mailchimp, HubSpot, Litmus 等）默认阻止
- 用户可白名单
- 显示「N 个跟踪像素已阻止」

### 4.7 邮件模板

- 用户保存常用回复模板
- 模板变量：`{{firstName}}`、`{{today}}`、`{{userSignature}}`
- 快捷键调用

### 4.8 联系人聚合

- 同一人多邮箱地址自动合并（基于 Contacts + 邮件 header 关联）
- 头像聚合（Gravatar / 联系人头像）

### 4.9 搜索

- 跨账户全文搜索
- 过滤：发件人 / 收件人 / 日期范围 / 含附件 / 已读未读 / 文件夹
- 实现：`CoreSpotlight` + 本地 SQLite FTS

### 4.10 附件管理

- 跨邮件附件浏览器
- 大附件（>25MB）走 Mail Drop（iCloud）/ Google Drive link
- 端上 PDF 预览（`PDFKit`）
- 端上图片 OCR（`Vision`）

### 4.11 RSVP / 日历集成

- 检测会议邀请（.ics）→ 一键 Accept / Decline / Maybe
- 自动加入 EventKit
- 邮件中显示日程冲突

### 4.12 邮件追踪检测与提示

- 收到邮件时显示发件人首封 / 重复发件人
- 检测 phishing 关键词（"verify your account"），给出提示（非自动判定）

### 4.13 多账户邮件规则

- IF（发件人 / 关键词 / 收件人 / 文件夹）→ THEN（移动 / 标星 / 转发 / Snooze）
- 仅本地执行（不写入服务器规则，避免影响 web 客户端）

### 4.14 Apple Watch 通知

- 重要邮件 Watch 推送
- Watch 上 Quick Reply（语音 / 模板）

### 4.15 Widget / Live Activity

- 收件箱未读数 Widget
- Live Activity：等待发送的 Snoozed / Send Later

### 4.16 主题与个性化

- 8+ 主题
- 紧凑 / 标准 / 舒适 三种密度
- 头像形状 / 时间格式 / 列表样式

### 4.17 离线

- 最近 30 天邮件本地缓存
- 离线写邮件 + 排队发送
- 所有 IMAP 操作幂等

---

## 5. 数据模型

```swift
@Model
final class MailAccountModel {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var emailAddress: String
    var provider: MailProvider
    var imapServer: String?
    var smtpServer: String?
    var oauthTokenIdentifier: String?       // → Keychain
    var passwordIdentifier: String?         // → Keychain
    var signature: String?
    var defaultColor: String                // hex
    var aliases: [String]
    var isEnabled: Bool
    var lastSyncedAt: Date?
}

enum MailProvider: String, Codable {
    case gmail, icloud, outlook, office365, yahoo, exchange, imap
}

@Model
final class MailMessageCache {              // 本地缓存
    @Attribute(.unique) var id: UUID
    var accountID: UUID
    var folderName: String
    var uid: Int                            // IMAP UID
    var messageID: String                   // RFC 5322 Message-ID
    var threadID: String?                   // Gmail / X-GM-THRID
    var subject: String
    var fromName: String?
    var fromAddress: String
    var toAddresses: [String]
    var ccAddresses: [String]
    var date: Date
    var bodyPreview: String                 // 前 500 字符
    var bodyHTMLPath: String?               // 本地文件路径
    var isRead: Bool
    var isStarred: Bool
    var hasAttachments: Bool
    var aiSummary: String?                  // Foundation Models 缓存
    var aiCategory: MailCategory?
    var trackingPixelsBlocked: Int
    var snoozedUntil: Date?
}

enum MailCategory: String, Codable {
    case communication, notification, promotion, receipt, travel, social, other
}

@Model
final class SnoozeQueueItem {
    @Attribute(.unique) var id: UUID
    var messageCacheID: UUID
    var snoozedAt: Date
    var wakeAt: Date
    var deliveryStatus: SnoozeStatus
}

@Model
final class SendLaterQueueItem {
    @Attribute(.unique) var id: UUID
    var accountID: UUID
    var draftRFC822Path: String             // 本地 .eml
    var scheduledAt: Date
    var status: SendStatus
    var lastAttemptAt: Date?
    var lastError: String?
}

@Model
final class MailRule {
    @Attribute(.unique) var id: UUID
    var name: String
    var conditions: [MailRuleCondition]
    var action: MailRuleAction
    var isEnabled: Bool
    var order: Int
}

@Model
final class MailTemplate {
    @Attribute(.unique) var id: UUID
    var name: String
    var subject: String?
    var body: String                        // 含 {{var}}
    var shortcut: String?                   // 快捷输入
}
```

---

## 6. 技术架构

### 6.1 邮件协议层

```
┌─────────────────────────────────────┐
│  MailKit (iOS 18.4+, 优先)          │  Gmail / iCloud / O365
├─────────────────────────────────────┤
│  MailCore2 / Postal (开源 IMAP)     │  其他 IMAP/POP3
├─────────────────────────────────────┤
│  Network.framework (TLS 直连 SMTP)  │  发送
└─────────────────────────────────────┘
```

iOS 18.4+ 用 `MailKit` 优先（系统级邮件框架），不支持的协议用 [MailCore2](https://github.com/MailCore/mailcore2) Swift binding。

### 6.2 同步策略

- **首次同步**：最近 30 天邮件 header + 前 500 字符
- **增量同步**：IMAP IDLE（push）+ APNs（Gmail Push API）+ BGAppRefresh
- **全量正文**：用户打开邮件时按需拉取
- **去重**：基于 Message-ID

### 6.3 AI 摘要 / 分类流水线

```swift
// 摘要
func summarize(message: MailMessage) async throws -> String {
    let session = LanguageModelSession()
    let prompt = """
    Summarize this email in 3 short sentences:
    \(message.bodyPlainText.prefix(4000))
    """
    let response = try await session.respond(to: prompt)
    return response.content
}

// 分类
func classify(message: MailMessage) async throws -> MailCategory {
    // 用 NLEmbedding 计算与各类别中心的相似度（快）
    // 若不确定，回落到 Foundation Models（慢但准）
}
```

### 6.4 Snooze 实现

- 邮件 IMAP MOVE 到 `[App Name]/Snoozed` 文件夹
- 本地存 SnoozeQueueItem
- `BGTaskScheduler.shared.submit(BGAppRefreshTaskRequest)`
- 到时间 MOVE 回 INBOX，发本地通知

### 6.5 Send Later

- 本地 `.eml` 文件存 App Group container
- `BGAppRefreshTask` + `UNUserNotificationCenter` 双保险
- 失败重试：指数退避（30s / 5min / 30min / 4h）

### 6.6 跟踪屏蔽

- HTML 解析用 `WKWebView` (`WKContentRuleListStore` 阻止远程图片)
- 或预解析 HTML 字符串，替换 `<img src="http">` → 占位符
- 用户点"加载图片"才真正请求

---

## 7. 边界场景与兜底

| 场景 | 风险 | 兜底 |
|---|---|---|
| Gmail OAuth 过期 | 同步失败 | 弹系统重授权页 |
| Gmail API 配额耗尽 | 推送中断 | 降级到 IMAP IDLE |
| Exchange 服务器拒连 | 部分企业 | 显示明确错误，提示 IT |
| 大附件 (>50MB) | 内存爆 | 流式下载，磁盘缓存 |
| 含恶意脚本邮件 | XSS | WKWebView 沙箱 + CSP |
| 钓鱼邮件 | 用户被骗 | 显示发件域名 + 历史首次发件警示，不强行屏蔽 |
| Snooze 期间用户在 web 上回了邮件 | 状态不一致 | 唤醒时检查 read flag，若已读则不弹回 |
| Send Later 邮件超过 7 天未发 | 网络问题 | 提示用户检查 |
| 飞行模式时 Send Later 到时 | 静默失败 | 标记 pending，恢复后立即发 |
| 重复邮件（CC + BCC 同人）| 显示两次 | 基于 Message-ID 去重 |
| 邮件含会议邀请 | 误标 promotion | 检测 .ics 优先级最高 |
| 用户手动改分类 | AI 学不到 | 记录覆盖，下次该类邮件提高权重 |
| 同步过程 app 被杀 | 邮件状态不一致 | 启动时做 reconciliation |
| 数据库损坏 | 致命 | 自动 backup + 启动时校验 |
| 用户切换 iCloud 账户 | 缓存归属错 | 检测切换→提示重新登录账户 |
| 邮件正文超长（10MB HTML） | 卡死 | 截断渲染 + "查看完整" 链接 |
| 邮件无 Message-ID（不规范服务器） | 去重失败 | 用 UID + 服务器名 hash 兜底 |
| Snooze 文件夹不存在 | IMAP MOVE 失败 | 自动 CREATE，无权限则降级到本地标记 |
| 跟踪像素白名单冲突 | 用户混乱 | 每次访问的链接清单可审计 |
| Push 通知打不开邮件 | 死链 | 落地到收件箱列表，自动定位 |

---

## 8. 准确率指标

| 指标 | 目标值 | 测量方法 |
|---|---|---|
| AI 摘要相关性 | ≥ 85% 用户满意 | beta 调查 |
| AI 分类准确率 | ≥ 88% | 1000 邮件基准集 |
| 同步延迟（push 到本地）| ≤ 5s | 真机测试 |
| Send Later 准时率 | ≥ 99% | 自动化 |
| Snooze 唤醒准时率 | ≥ 99% | 自动化 |
| 跟踪像素检测召回 | ≥ 95% | 100 已知 tracker |
| 大邮件渲染时长 | ≤ 1s | 5MB HTML 测试 |
| 崩溃率 | ≤ 0.1% | TestFlight |

---

## 9. 测试用例矩阵（节选）

| TC ID | 场景 | 输入 | 期望 |
|---|---|---|---|
| TC-001 | Gmail OAuth 添加 | 完整流程 | 成功 |
| TC-002 | OAuth 过期 | 14 天未用 | 弹重授权 |
| TC-003 | iCloud 添加 | App 密码 | 成功 |
| TC-004 | 多账户合并收件箱 | 3 账户 | 时间线正确 |
| TC-005 | AI 摘要英文 | 长邮件 | 3 句话相关 |
| TC-006 | AI 摘要中文 | 中文长邮件 | 中文 3 句 |
| TC-007 | AI 回复短 | Reply Short | ≤ 50 字 |
| TC-008 | AI 回复中 | Reply Standard | ≤ 150 字 |
| TC-009 | Snooze 1h | 设 1h | 1h 后弹回 |
| TC-010 | Snooze 明早 | 设 9am | 明早 9am 弹回 |
| TC-011 | Send Later 周一 8am | 周日设 | 准时发 |
| TC-012 | Send Later 离线 | 飞行模式 | 恢复后发 |
| TC-013 | 跟踪像素阻止 | Mailchimp 邮件 | N 个被阻止 |
| TC-014 | RSVP .ics | 会议邀请 | 一键加 EventKit |
| TC-015 | 附件 PDF 预览 | 5MB PDF | 顺畅滚动 |
| TC-016 | 大附件 100MB | Mail Drop | 上传到 iCloud |
| TC-017 | 多账户搜索 | "invoice" | 跨账户匹配 |
| TC-018 | 邮件规则触发 | 发件人 = boss | 自动标星 |
| TC-019 | Watch 推送 | 重要邮件 | Watch 显示 |
| TC-020 | Quick Reply Watch | 模板回复 | 发送成功 |
| TC-021 | Widget 未读数 | 主屏 | 实时更新 |
| TC-022 | 钓鱼检测 | "verify account" | 提示 |
| TC-023 | 重复邮件去重 | CC 自己 | 显示一次 |
| TC-024 | 离线写邮件 | 飞行 | 排队 |
| TC-025 | 错密码 | IMAP 401 | 明确错误提示 |

---

## 10. 防 bug 设计

- IMAP UID 持久化，断线重连后从最后 UID + 1 继续
- 所有发送操作幂等（Send Later 重发不会重复）
- HTML 渲染走 WKWebView 沙箱
- 本地缓存数据库每周自动 VACUUM
- 邮件正文 HTML 本地文件存储，DB 只存路径

---

## 11. 隐私与合规

- **零云端副本**：开发者不持有任何邮件数据
- 凭证 100% Keychain
- AI 摘要 / 回复全部端上（Foundation Models）
- iCloud 同步可关；走用户私有容器
- 无 analytics SDK，crash 只用 Apple 系统的 MetricKit
- App Privacy 标签：「Data Not Collected」

---

## 12. 商业化

### 12.1 定价

| 档位 | 价格 | 解锁 |
|---|---|---|
| 免费试用 | 14 天 | 全功能 |
| 一次买断 | $39.99 | 全功能 |
| 主题包 | $4.99 ea | 6 套 |
| iPad / Mac | Universal | 包含 |

### 12.2 增长

- **冷启动**：Hacker News / r/iPhone / Spark refugee 群
- **ASO 关键词**：`email client no subscription`、`spark mail alternative`、`private email app`、`offline ai email`
- **内容**：「为什么我从 Spark 迁出来」系列文章

### 12.3 收入预测

| 周期 | 下载 | 转化 | 净收入 |
|---|---|---|---|
| Year 1 | 60,000 | 6% | $100,800 |
| Year 2 | 130,000 | 5.5% | $200,000 |
| Year 3 | 200,000 | 5% | $280,000 |

---

## 13. 开发优先级与里程碑

### v1.0（MVP，12 周）
- Gmail / iCloud / IMAP 添加
- 统一收件箱
- 基础邮件操作（read / archive / delete / star）
- 端上 AI 摘要
- 主屏 Widget（未读数）
- StoreKit 2 买断

### v1.1（+ 3 周）
- Snooze + Send Later
- AI 回复建议
- 自动分类

### v1.2（+ 3 周）
- 跟踪像素屏蔽
- 邮件模板
- 智能手势

### v1.3（+ 4 周）
- Outlook / O365 OAuth
- 邮件规则引擎
- 搜索 + Spotlight
- Apple Watch

### v2.0（+ 6 周）
- Exchange ActiveSync
- iPad 三栏
- Mac 版（Catalyst）
- Live Activity

### v2.1（+ 4 周）
- 高级附件管理（大文件流式）
- 钓鱼检测
- Vision Pro

---

## 14. 风险与对策

| 风险 | 概率 | 影响 | 对策 |
|---|---|---|---|
| Gmail API 审核 6 周以上 | 高 | 致命 | 提前提交；同时支持 IMAP 兜底 |
| MailKit 文档少 / bug | 高 | 高 | 早期投入工程；保留 MailCore2 fallback |
| Exchange 协议复杂 | 高 | 中 | V1 不支持，V2 加 |
| Apple Mail 持续增强 | 中 | 中 | 主打 Apple Mail 没有的：多账户聚合 + Snooze + 跟踪屏蔽 |
| 邮件迁移阻力（用户不愿换）| 极高 | 高 | 提供 Spark 导入工具；签名 / 文件夹一键同步 |
| AI 摘要质量不够 | 中 | 中 | 用户可隐藏 AI 区域 |
| iOS 18.1+ 用户基数 | 中 | 中 | iOS 17 降级到 NLEmbedding 分类，不做 AI 摘要 |
| 隐私事故（缓存泄漏） | 低 | 致命 | 每月安全审计 + bug bounty |
| 一次买断 LTV 上限 | 中 | 中 | Mac / Vision Pro Universal + 主题包 |
| 钓鱼检测误报 | 中 | 中 | 永不自动隔离，只提示 |
