
Message Buffer for Gemini API
----

> Respo web page based on [calcit-js](https://github.com/calcit-lang/calcit).

Demo https://r.tiye.me/Termina/msg-buffer/ .

Browse `calcit.cirru` source online: <a href="https://repo.calcit-lang.org/calcit-viewer/?repo=Memkits/toadflax" target="_blank" rel="noopener noreferrer">Calcit Viewer</a>.

Docs https://ai.google.dev/gemini-api/docs/get-started/tutorial?lang=rest#text-and-image_input .

Configurations:

- `gemini-key` in localStorage
- 模型由界面选择，当前映射以 `app.comp.container/pick-model` 为准；本轮不更换模型或服务端接口。

### Calcit 0.44.0 使用者影响

使用配对的 CLI 和 `@calcit/procs` 0.44.0，重新安装依赖并构建。章节、会话、模型选择、SDK 请求和旧存档格式保持；页面 HUD 保留。Alerts 更新至 0.14.9，组件与派发回调声明其实际状态和 I/O 效果。有状态的 Markdown 和中止控件不再通过纯函数 memo 缓存，可能增加渲染计算。

### Calcit 0.42.1 历史迁移

使用配对的 CLI 和 `@calcit/procs` 0.42.1 重新安装并构建。章节工具的返回值由具名 union 检查，SDK 继续接收原 JSON 字段，缺失邻章继续编码为 `null`。聊天状态补丁使用具名联合类型，旧事件中的 nil 仍表示清空可选字段。旧存档和页面 HUD 沿用现有行为。 开发模式的 Reel 面板在受管理的渲染帧中创建。 正式依赖更新为 Alerts 0.14.4、Reel 0.11.1、Feather 0.6.5、Markdown 0.9.1、UI 0.15.3、Respo 0.19.9、Bisection Key 0.0.47 与 JS FFI 0.2.16。

### Calcit 0.40.0 历史迁移

升级后重新安装依赖并构建。旧章节、会话和配置沿用原存档格式与默认值。成功恢复且首次渲染完成后才注册保存。模型、服务地址、请求协议和页面 HUD 沿用原行为。

应用派发使用具名 Op，操作解码器负责核对组件边界传入的枚举，组件游标使用 Respo 的 CoordKey union，Reel 控制使用独立回调。旧存档的同名记录转成 Map，经字段检查后重建本地类型。工具内部用 Option 表达缺失邻章，SDK 响应继续编码为 JSON null。

官方 Linux 已通过正式依赖、511 个定义、完整 strict、原存档往返、原 11 项离线回归及前端构建。验收使用合成 SDK 数据。

### 0.30.1 历史迁移

此前的迁移使用配对的正式 CLI/procs **0.30.1**；版本声明不等于源码验收或已部署。
升级需同步完整依赖图、重新生成 JS 并刷新页面。UI 0.8 的基础样式可能变化。
旧存档会在读取时转换为真实 Struct/Option；保留缺省值和章节排序，
不要求删除 localStorage。发送入口已修正配置/会话及 dispatch/配置的参数顺序。
请求前同步设置加载状态，Agent 工具结束时保留最终回答，不再被旧会话状态覆盖。

此前 alpha.5 的完整 strict workflow、存档原生回归和现有入口的 11 项 JS 测试通过，
显式 unsafe 已清零。JS 测试保留原 6 项场景，新增合成输入检查、实际异步 SDK 入口及单轮
章节工具链路。浏览器已用合成数据验证创建/切换章节、配置保存、模型菜单、历史选择和正常入口
刷新恢复；空闲时不会再显示 Loading。它们不等于真实服务验收，多工具/多轮和取消仍需审阅。
不使用真实 API key 或调用付费模型，不合并或部署生产；本轮正式图仍需独立完成全部门禁和实际验收。

本轮清理代码及附带测试中的旧 Option helper，Map merge 使用接收者方法，
保留原默认值和原断言。启动先成功恢复存档及首次渲染，再注册保存/watch/输入策略，
避免加载失败后离页或 visibilitychange 覆盖原值。解析失败的保护不等于全量存档结构校验。
两处邻章查询用显式 Option match 表达缺失 nil / 存在摘要 Map，保留原工具协议，
不以强转规避 `.fold` 的单一返回类型推导。
保留真正的 `hud!` 热更新成功/错误路径，不改成 raise；不增加质量预算、永久审计脚本或测试框架。

正式准备 CI [40120640765](https://github.com/Memkits/toadflax/actions/runs/40120640765)
已通过严格依赖安装、工具链配对、全定义检查、完整 strict（诊断为空）、原存档测试、
原 11 项离线 JS 测试及生产构建。生成源码经官方产物 SHA256 和全部 134 个定义视图核对。
这不等于最终 PR 上传、浏览器交互或坏存档启动/离页验收已经完成，也不是生产部署授权。

声明依赖采用已发布正式 tag，不使用 main/hash；移除没有应用导入/调用的 Lilac，
仍保留实际使用的 Markdown、Memof、Alerts 和 Bisection Key。历史说明和模型信息以实际代码为准，
后续会随完整验收更新；历史 llms 示例不是当前命令合同。
正式图：Alerts 0.10.58、Reel 0.6.42、Feather 0.4.31、Markdown 0.4.60、UI 0.8.1、
Respo 0.16.126、Bisection Key 0.0.37、js-ffi 0.2.6、Memof 0.0.40；保留真实传递 std 0.2.43。
本轮不升级 AI SDK、不改变模型、代理地址、请求协议或取消语义；不声称多轮/取消或真实付费服务已验收。

### Workflow

长度调用收敛：11 处已声明为 List、2 处已声明为 String 的 `count` 改为 `.len`，
字符串仍按 Unicode 字符计数，不改为 UTF-16 长度或 UTF-8 字节数。配置、存档、SDK、模型、
HUD 和请求协议不变。官方 Linux 0.30.1 [准备 CI](https://github.com/Memkits/toadflax/actions/runs/40159604846)
在修改前后均通过全部定义、完整 strict、原生存档测试、11 项离线 SDK 回归及构建；
不代表真实服务、浏览器坏存档或生产部署验收。临时迁移脚本和工作流不进入此分支。

https://github.com/calcit-lang/respo-calcit-workflow

使用配对的正式 Calcit/procs `0.62.0`，不要混用全局旧 CLI。安装 JS 依赖执行
`yarn install --immutable`。Calcit 模块的正式 tag 已声明在 `deps.cirru`；严格 Caps 安装、工具链和完整门禁由 Linux PR CI 验收。
本地不执行 Caps（包括只读命令）或编译/检查/codegen/Snapshot mutation；只读 query/tree 视图允许，写入与完整门禁由官方 Linux 0.44.0 CI 执行。Node 24、Yarn 4.18.0、Vite 8.3.3。

Only `calcit.cirru` and `deps.cirru` are canonical; CI rejects retired
`compact.cirru` and `package.cirru`. Edit the Snapshot through the installed
Calcit CLI, following `calcit docs agents --contract` and live command help.
The older `llms/` guides retain historical examples, not current CLI signatures.

依次运行 `calcit --check-only --all-defs`、`calcit fix --workflow strict --verify`、
`calcit test --require-match`、`calcit js`，再执行
`node --test tests/reader-regression.test.mjs`。测试必须使用刚生成的 JS，不能复用旧版本输出。
构建执行 `VITE_BASE_URL=https://cos-sh.tiye.me/Memkits/toadflax/ yarn build`。
现有工作流已替换旧 check-public，使用全部定义检查、完整 strict 和存档回归；
本地通过不等于独立 CI 的依赖解析、构建和上传已通过。
共享字体、外部图标和原服务器部署路径未改。离线测试不调用 Gemini 或消耗 API 额度。

PR 预览路径包含 PR 编号、运行编号和重试次数，避免覆盖其他运行的资源；生产路径保持不变。上传及公开访问校验仅使用正式 COS Action 1.3.0 内置 verify，不保留重复 CDN 校验测试；各 PR/生产队列保留待运行任务，不取消正在上传的任务。

本轮包括源码和类型迁移，不只是前端发布配置。模型名称、代理服务 base URL 和原请求协议
保留；真实服务、取消和多工具链路尚未验收，不应仅凭本地测试触发生产部署。

`yarn dev` 先编译一次再启动 Vite；实时修改 Calcit 时另开终端运行 `calcit calcit.cirru js -w`，无需增加 concurrently。

### License

MIT
