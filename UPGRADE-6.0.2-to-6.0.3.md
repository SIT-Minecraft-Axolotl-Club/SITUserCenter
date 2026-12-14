# 从 6.0.2 升级到 6.0.3

备份 → 用 6.0.3 的文件覆盖旧目录（保留 `.env` 和 `storage/`）→ 清掉旧缓存 → 打开网站。

---

## 适用场景

环境要求：

- PHP 8.1 及以上（推荐 8.3）
- PHP 扩展：`pdo`、`openssl`、`gd`、`mbstring`、`tokenizer`、`ctype`、`xml`、`json`、`fileinfo`、`zip`、`imagick`
- MySQL 8 / MariaDB 10.6+

---

浏览器访问站点首页。**第一次访问会自动完成下面的动作**：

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
- `storage/logs/laravel.log` 无新报错

---

## 回滚

1. 解压备份覆盖回站点目录。
2. 恢复数据库。
3. 重载 PHP-FPM / Web 服务器。

旧目录和数据库备份确认新版稳定后再删。

---
