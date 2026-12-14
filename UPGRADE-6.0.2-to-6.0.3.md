# 从 6.0.2 升级到 6.0.3

备份 → 用 6.0.3 的文件覆盖旧目录（保留 `.env` 和 `storage/`）→ 清掉旧缓存 → 打开网站。

本版本是纯上游 Blessing Skin 基座（Laravel 10），数据库变更只有一条新增迁移，升级路径和 6.0.2 → 6.0.3（SIT 旧包）一致。

---

## 适用场景

环境要求：

- PHP 8.1 及以上（推荐 8.3）
- PHP 扩展：`pdo`、`openssl`、`gd`、`mbstring`、`tokenizer`、`ctype`、`xml`、`json`、`fileinfo`、`zip`、`imagick`
- MySQL 8 / MariaDB 10.6+

---

## 步骤

1. **备份**：站点目录 + 数据库。
2. **覆盖**：解压 6.0.3 到站点目录，覆盖同名文件。保留 `.env` 与 `storage/`（皮肤、头像、日志、`install.lock` 都在里面）。
3. **清缓存**（可选但推荐）：

   ```bash
   rm -rf storage/framework/views/* storage/framework/cache/data/* bootstrap/cache/*.php
   ```

4. **打开网站**。第一次访问会自动完成下面的事：

   1. `php artisan migrate` —— 补上 6.0.3 的数据库变更
   2. 把设置里的版本号写成 `6.0.3`
   3. 清空模板缓存
   4. 重写 `storage/install.lock`

   只要首页正常显示、没有跳转到 `/setup`，升级就完成了。第一次访问可能比平时慢几秒，属正常。

也可以用命令行做同样的事：

```bash
cd "$SITE"
php artisan update
```

---

## 升级后检查

- 首页 200；后台 →「更新」页（`/admin/update`）里显示的当前版本是 6.0.3
- 登录页、注册页 200，能正常登录
- `/skinlib` 正常，皮肤/披风/头像都能显示
- 确认 `storage/install.lock` 存在，`/setup` 不再可用
- `storage/logs/laravel.log` 无新报错

---

## 行为变化

- **验证链接、重置链接结构变化**：路由多了 `hash` 段（`/auth/verify/{uid}/{hash}`、`/auth/reset/{uid}/{hash}`）。
  - 升级前已发出、尚未点击的链接会 404，需要让用户重新发送。
  - 新链接：邮箱验证 1 小时有效、改邮箱即失效；密码重置 1 小时有效、用一次即失效。
- **`?lang=` 未识别值**：不再落库，直接回退到默认语言（`zh_CN.name`、`de_DE` 这类以前会 500 或写坏账号的值现在安全）。
- **未登录/无邮箱账号**：不再因为向 `hash()`、`Mail::to()` 传 `null` 而报弃用告警。

---

## 回滚

1. 解压备份覆盖回站点目录。
2. 恢复数据库。
3. 重载 PHP-FPM / Web 服务器。

旧目录和数据库备份确认新版稳定后再删。

---

## 从 SIT 旧版 6.0.3 升级

旧包与本包功能集一致，都是「上游 6.0.2 功能集 + PHP 8.3」。可以直接按上面步骤覆盖；若你想彻底摆脱旧包里残留的文件，建议不要覆盖，而是：

1. 新目录解压本包，配置 `.env`（复制旧的）。
2. 把旧的 `storage/` 整个搬过来（含 `install.lock`、皮肤、头像）。
3. 切换站点根目录，访问一次让程序执行 `migrate`。
