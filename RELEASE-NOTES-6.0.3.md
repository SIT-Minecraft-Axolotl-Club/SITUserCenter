# SITUserCenter 6.0.3（PHP 8.3，纯上游基座）

本版本直接基于上游 Blessing Skin `dev` 分支构建（Laravel 10，`php: ^8.1`），**不含任何 SIT 自有功能或改动**。相对仓库上一版 6.0.3 安装包，代码基线换成了纯上游，只保留 PHP 8.3 兼容所必需的升级，以及三个上游尚未合并的安全修复。

## 与上一版 6.0.3 安装包的区别

- **代码基线**：纯上游 `bs-community/blessing-skin-server` `dev`（`52f6fefe`），不再从 SIT 分支打包，不存在 SIT 定制残留（校园邮箱文案、socialite 配置、自定义打包脚本等一律不带）。
- **安装包干净**：不再包含构建机的运行时状态（`storage/install.lock`、编译后的 Twig/Blade 缓存、`.env`、`bootstrap/cache/*.php`）。全新部署访问 `/` 会正常跳转安装向导，不会 500。
- **可追溯**：全部改动是两个上游 PR 的移植、一个上游 PR 的部分修复，加上版本号与空值防护，逐条列在下面，没有夹带其它内容。

## 相对上游 `dev` 的改动

| 改动                             | 来源                                                                                  | 说明                                                                                                                                                                                                                           |
| -------------------------------- | ------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 邮箱验证链接绑定邮箱并限时       | 上游 [#676](https://github.com/bs-community/blessing-skin-server/pull/676)            | 链接原来是永久签名且只签用户 ID：链接一旦泄露可以一直用，且改邮箱后旧链接仍然有效，可被用来绑定任意邮箱。现在链接是 1 小时有效的临时签名，并带上签发时邮箱的 SHA-256；改邮箱或超时即失效。                                     |
| 密码重置链接一次性               | 上游 [#675](https://github.com/bs-community/blessing-skin-server/pull/675) 的重置部分 | 重置链接原来只签用户 ID，1 小时内可重复使用。现在链接额外绑定当时的密码哈希，重置成功后立即失效。                                                                                                                              |
| `?lang=` 严格校验                | 上游 [#685](https://github.com/bs-community/blessing-skin-server/pull/685)            | `Arr::has()` 按点路径解析，`?lang=zh_CN.name` 能通过校验并写进账号，之后该账号每个页面都在 `filemtime()` 处 500。现在按字面键匹配并解析别名，未知值回退且不落库；缺失翻译文件也不再致命。                                      |
| 版本号 6.0.3                     | —                                                                                     | `config/app.php` 与 `package.json`。                                                                                                                                                                                           |
| 插件市场默认源改到社团镜像       | —                                                                                     | `config/plugins.php` 的 `registry` 默认值改为 `https://skin.sitmc.club/plugins-dist/registry_{lang}.json`（上游默认是 `bs-plugins.littleservice.cn`）。`PLUGINS_REGISTRY` 环境变量仍可覆盖，逗号分隔多源仍然支持。             |
| 超级管理员看不到「管理面板」入口 | —                                                                                     | 模板用 `auth_user().admin` 判断，这在 Twig 3.10+ 上不再回退到 `isAdmin()`（Eloquent 模型的 `__get` 让 Twig 走了属性分支），于是侧栏、公告组件、注销提示的管理员分支全部不渲染。补一个 `getAdminAttribute()` 访问器，模板不动。 |

`#675` 的邮箱验证部分与 `#676` 解决同一问题，采用 `#676`（不需要新增数据库字段）；`#675` 的重置链接问题按上表单独修掉。两个 PR 的原始补丁都未直接套用，改动以最小化方式重新实现。

## PHP 8.3

- Laravel 10.48.25，`php: ^8.1`，在 **PHP 8.3.36** 上验证。
- 236 项 PHPUnit 测试全部通过（含新增的验证链接、重置链接、语言回退、admin 属性用例）。
- 完成全新安装端到端验证：安装向导 → 首页 → 登录 → 后台 → 皮肤库 → `/user` → 多语言切换，均 200，日志无报错、无弃用告警。
- 为 PHP 8.x 的弃用策略补了空值防护：账号没有邮箱时不再向 `hash()` 或 `Mail::to()` 传 `null`。

## 安装包

- `SITUserCenter-6.0.3-php83.zip`
- `SITUserCenter-6.0.3-php83.tar.gz`

两个包内容完全一致（7904 个文件，逐文件 SHA256 相同），解压即站点根目录，无多余外层目录。包内已含 `vendor`（no-dev，123 个包）与构建好的 `public/app`（107 个文件），部署时不需要 `composer install`，也不需要前端构建。

## 环境

- PHP 8.3（8.1、8.2 亦可）
- 扩展：`pdo`、`openssl`、`gd`、`imagick`、`mbstring`、`tokenizer`、`ctype`、`xml`、`json`、`fileinfo`、`zip`
- MySQL 8 / MariaDB 10.6+
- Nginx / Apache，站点根目录指向 `public/`

## 升级

从 6.0.2（或上一版 6.0.3）升级请阅读 [UPGRADE-6.0.2-to-6.0.3.md](UPGRADE-6.0.2-to-6.0.3.md)。

**升级前请注意**：验证链接与重置链接的 URL 结构变了（多了 `hash` 段），升级前发出的链接一律失效，需要让用户重新发送。

## 校验

```text
SHA256 (zip):    92CE557538619EA02D68F7018395A6E5737ED3EA89308C4B8271DAA5FFC0D62E
SHA256 (tar.gz): F70CB4139C352583CA9F29667C079FD0F6811B7207474143AD3BE9B72205D03E
```

> **2026-12-14 修正记录**
>
> 1. 首次上传的包漏了 `resources/views/assets/*.twig`（5 个由 webpack 生成、被 `.gitignore` 排除的模板），导致安装向导和全站页面 `<head>` 里没有任何 `<link>`/`<script>`，站点变成裸 HTML；同时 `bootstrap/cache/.gitignore` 被误删。已补入，文件数 7898 → 7904。
> 2. 补上 `User::getAdminAttribute()`：Twig 3.18 下 `auth_user().admin` 恒为 `null`，超级管理员的「管理面板」入口、公告和注销提示的管理员分支都不显示。
>
> **下载过旧包的请重新下载。**

发布前对**从发布包解压出来的站点**做过以下验证（不是对源码目录）：

1. 全新数据库 + 安装向导走完，首页 200，后台可登录，皮肤库、`/user`、`/api` 均 200。
2. 邮箱验证链接：签发地址可打开（200），改邮箱后同一链接 403。
3. 密码重置链接：可打开（200）、可重置一次（`code: 0`）、之后同一链接 403（两次）。
4. 多语言回退：`?lang=zh_CN.name`、`?lang=zh_CN.short_name`、`?lang=ru`、`?lang=en_US` 均 200。
5. 未签名验证链接 403；`public/app` 静态资源 200。
6. 页面 `<head>` 里确实输出了 `/app/spectre.*.css`（安装向导）与 `/app/style.*.css`、`/app/app.*.js`（站点），并且这些资源都是 200。
7. 插件市场（`/admin/plugins/market/list`）从 `skin.sitmc.club` 拉到 45 个插件，`dist` 地址指向该镜像。
8. 超级管理员登录后 `/user` 侧栏确实输出指向 `/admin` 的「管理面板」链接，`/admin` 也可正常打开。
9. 整个过程 `storage/logs/` 没有生成任何日志文件，即没有错误也没有弃用告警。

## 已知事项

- 上游 `dev` 自 6.0.2 以来未发正式版，本版本把 `dev` 作为 6.0.3 的基线；上游日后发版时，这里的三个修复应替换成上游实现。
- `main` 已指向本版本（提交 `56cb5d11` 起）：它有两个父提交——上游 `dev` 线与旧的 SIT 分支线，代码树取的是纯上游基座，SIT 定制的文件不会出现在工作树里，只作为历史保留。
- 包内未附带 `RELEASE-NOTES`、`UPGRADE` 文档，二者作为 release 附件单独提供，目录结构与上游发布包一致。

## 许可证

MIT，与上游 Blessing Skin 一致。上游版权归 `printempw` 及贡献者所有。
