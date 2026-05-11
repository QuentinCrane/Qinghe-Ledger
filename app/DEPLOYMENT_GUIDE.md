# 部署指南 (Deployment Guide) - 阿里云/轻量应用服务器

本指南将指导您如何将生活费预算应用部署到阿里云服务器（ECS 或轻量应用服务器），让其他人可以通过公网访问。

## 1. 准备工作

### 服务器准备
- **购买服务器**：推荐阿里云 "轻量应用服务器" (Lightweight Application Server) 或 ECS。
- **操作系统**：推荐选择 **Ubuntu 20.04/22.04 LTS** 或 **CentOS 7/8** (本指南以 Ubuntu 为例)。
- **防火墙设置**：在阿里云控制台的"防火墙/安全组"中，务必**开放 80 端口 (HTTP)** 和 **443 端口 (HTTPS)**。

### 数据库准备 (Supabase)
由于本项目后端依赖 Supabase，您需要确保拥有一个 Supabase 项目。
1. 注册/登录 [Supabase](https://supabase.com)。
2. 创建一个新项目。
3. 获取项目的 `Project URL` 和 `anon key` (在 Settings -> API 中)。

## 2. 本地构建项目

在您的本地电脑上执行以下操作：

1. **创建生产环境配置文件**：
   在项目根目录下创建一个 `.env.production` 文件，填入您的 Supabase 信息：
   ```env
   VITE_SUPABASE_URL=您的Supabase项目URL
   VITE_SUPABASE_ANON_KEY=您的Supabase匿名Key
   ```

2. **打包构建**：
   打开终端，运行以下命令生成静态文件：
   ```bash
   npm run build
   ```
   构建完成后，您会在项目根目录下看到一个 `dist` 文件夹。这个文件夹包含了网站的所有代码。

## 3. 服务器环境配置

使用 SSH 连接到您的阿里云服务器（推荐使用 Termius, Xshell 或 VS Code Remote SSH）。

### 安装 Nginx Web 服务器
Nginx 是高性能的 Web 服务器，用于托管您的静态网页。

```bash
# 更新软件源
sudo apt update

# 安装 Nginx
sudo apt install nginx -y

# 启动 Nginx 并设置开机自启
sudo systemctl start nginx
sudo systemctl enable nginx
```
*(如果直接在浏览器输入服务器 IP 能看到 "Welcome to nginx"，说明安装成功)*

## 4. 上传代码到服务器

您需要将本地的 `dist` 文件夹上传到服务器。
推荐使用 SCP 命令或 FileZilla 软件。

**假设上传路径为 `/var/www/budget-app`**：

1. **在服务器创建目录**：
   ```bash
   sudo mkdir -p /var/www/budget-app
   # 修改权限，确保您有权上传
   sudo chown -R $USER:$USER /var/www/budget-app
   ```

2. **上传文件** (在本地电脑执行)：
   ```bash
   # 使用 scp 命令上传 (将 dist 文件夹内的内容上传到服务器目录)
   scp -r dist/* root@您的服务器IP:/var/www/budget-app/
   ```
   *(Windows 用户也可以使用 WinSCP 或 FileZilla 拖拽上传)*

## 5. 配置 Nginx

我们需要配置 Nginx 让它指向您的文件，并处理 React 的路由（防止刷新页面 404）。

1. **创建配置文件**：
   ```bash
   sudo nano /etc/nginx/sites-available/budget-app
   ```

2. **填入以下内容**：
   *(请将 `server_name` 后的 `_` 改为您的域名，如果没有域名则保持 `_`)*

   ```nginx
   server {
       listen 80;
       server_name _;  # 如果有域名，填写域名，例如 example.com

       root /var/www/budget-app;
       index index.html;

       # 处理 React 单页应用路由
       location / {
           try_files $uri $uri/ /index.html;
       }

       # 开启 Gzip 压缩 (加速加载)
       gzip on;
       gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript;
   }
   ```

3. **启用配置**：
   ```bash
   # 创建软链接
   sudo ln -s /etc/nginx/sites-available/budget-app /etc/nginx/sites-enabled/

   # 删除默认配置 (可选，避免冲突)
   sudo rm /etc/nginx/sites-enabled/default

   # 检查配置是否正确
   sudo nginx -t

   # 重启 Nginx
   sudo systemctl restart nginx
   ```

## 6. 访问与测试

现在，在浏览器中输入您的 **阿里云服务器公网 IP 地址**，应该就能看到您的网站了！

### 常见问题排查
- **无法访问**：检查阿里云控制台的**安全组/防火墙**是否开放了 80 端口。
- **页面空白**：按 F12 查看控制台报错。如果是 Supabase 连接错误，请检查步骤 2 中的 `.env.production` 是否正确，并重新构建上传。
- **刷新报 404**：检查 Nginx 配置中的 `try_files $uri $uri/ /index.html;` 是否存在。

---

## 7. (进阶) 绑定域名与 HTTPS

如果您购买了域名：
1. 在域名控制台将域名解析 (A 记录) 到服务器 IP。
2. 使用 Certbot 免费申请 SSL 证书：
   ```bash
   sudo apt install certbot python3-certbot-nginx
   sudo certbot --nginx -d 您的域名
   ```
   按照提示操作即可自动开启 HTTPS。
