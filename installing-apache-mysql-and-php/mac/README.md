# Configure Apache, MySQL, and PHP on macOS Monterey and Ventura

This tutorial will walk you through the installation of a LAMP stack for macOS Monterey (12.7.6) and Ventura (13.7). We’ll configure the *pre-installed* version of Apache, download and configure MySQL 9.0.1 from Oracle, and then install and configure PHP 8.3 via Homebrew.

**Note**: This was also tested in macOS  running version .

---

## Install MySQL

Download the Community Server version of MySQL, [version 9.1 as of this writing for Ventura](https://dev.mysql.com/downloads/mysql/), or [8.034 of MySQL for Monterey](https://downloads.mysql.com/archives/community/?tpl=files&os=33&version=8.0.34&osva=macOS%2013%20(x86%2C%2064-bit)#downloads). Choose the **DMG Archive** version of the installer for the chip on your machine: **x86, 64-bit** for Intel chips; **ARM, 64-bit** for the Apple M1, M2, and M3 chips. Make sure to take all the defaults during the installation process.

You should have access to MySQL from The Terminal. Check before you proceed: Launch The Terminal, then type `which mysql`. Your response should be akin to, `/usr/local/mysql/bin/mysql`. If the response is `not found`, then look at the MySQL entry in `System Settings`. The path to the MySQL binaries appears under the large version number on the right.

Launch The Terminal and log in as `root`, then run the `status` command. Ensure that `Server characterset`, `Db characterset`, `Client characterset`, and `Conn. characterset` are all set to `utf8mb4`.

---

## Install PHP

Use [Homebrew](https://brew.sh/) to install PHP:

```bash
brew install php
```

**Note**: Pay attention to the `caveats` page at the conclusion of the installation. It contains paths you’ll need in a future step. If you miss it, run `brew info php` at anytime to retrieve the caveats info.

---

## Configure Apache

**Note**: You will be asked repeatedly for the password associated with the current user anytime you save `httpd.conf`, starting with step 2 below.

### 0. Ensure Only the Pre-Installed Version is Installed

Before you begin, make sure you only have *one* Apache installation, and that it‘s the default. Run the following command:

```bash
which httpd
```

The Terminal should respond with only a single entry, akin to `/usr/sbin/httpd` or `/usr/sbin/apachectl`. If you have more than one entry, then you have more than a copy of Apache in addition to the pre-installed version. Ensure only the version in the `sbin` directory, the pre-installed version, is the one you’re using.

### 1. Put `/etc/apache2` under Git control: `sudo git init`

### 2. Open Then Save `/etc/apache2/httpd.conf` in your editor

This step strips whitespace from the file. It assumes that you have your editor configured to strip unnecessary whitespace from files.

### 3. Load the PHP Module in `httpd.conf`

Look for the following line

```apacheconf
#PHP was deprecated in macOS 11 and removed from macOS 12
```

Replace it with:

```apacheconf
LoadModule php_module /usr/local/opt/php/lib/httpd/modules/libphp.so
```

**Note**: The above module is installed by PHP.

### 3. Set a Handler for PHP

```apacheconf
<FilesMatch \.php$>
    SetHandler application/x-httpd-php
</FilesMatch>
```

### 4. Have the Server Also Serve `index.php` From a Folder

Look for the `<IfModule dir_module>` entry, then update it to handle `index.php`:

```apacheconf
DirectoryIndex index.php index.html
```

### 5. Sign the PHP Module

1. [How to create Certificate Authority for Code Signing in macOS](https://www.simplified.guide/macos/keychain-ca-code-signing-create)
2. [How to Sign Homebrew PHP Module in macOS](https://www.simplified.guide/macos/apache-php-homebrew-codesign)

### 6. Restart/Bounce the Server

```bash
sudo apachectl graceful
```

See the [Apache-Related Commands](../some-apache-commands.md) file for more commands.

---

## Configure Apache to Work With a Home Directory

### 1. Again, open `/etc/apache2/httpd.conf` in an editor

### 2. Enable User Home Directories

Enable user home directories by uncommenting the following line:

```apacheconf
#Include /private/etc/apache2/extra/httpd-userdir.conf
```

Save the file.

### 3. Enable the `userdir` Shared Object

Search for `LoadModule userdir`. This will yield a result that looks like either of the following, each behind a comment:

```apacheconf
LoadModule userdir libexec/apache2/mod_userdir.so
```

or

```apacheconf
LoadModule userdir_module libexec/apache2/mod_userdir.so
```

Uncomment the line, then save the file.

### 4. Update `User` and `Group`

Search for the `IfModule unixd_module` tag. Within it you’ll find `User` and `Group`, each of which likely has a `_www` value, like the following:

```apacheconf
User _www
Group _www
```

For `User`, change `_www` to your Mac’s current user short name. (Type `whoami` in The Terminal to get this value.) For `Group`, change `_www` to `staff`.

Mine would look like…

```apacheconf
User royv
Group staff
```

Save the file. This is the last change to `httpd.conf`, so you may now close it.

### 5. Enable The Sites Folder

Open `/etc/apache2/extra/httpd-userdir.conf` in your editor, then uncomment the
line:

```apacheconf
#Include /private/etc/apache2/users/*.conf
```

Save and close the file.

### 6. Create The Folder That Will Hold Your Sites

Create a folder called `Sites` in your home folder. For example, on my system
the path would be `/Users/royv/Sites`.

### 7. Add Your User-Specific Config File

Navigate to the `/etc/apache2/users` folder and see if you have a `.conf` file with your computer’s short name in the file name. In my case, I’d look for `royv.conf`. (Type `whoami` in The Terminal to get your short name.) If it doesn’t exist, create it (you’ll be asked for your current user’s password):

```bash
sudo touch $(whoami).conf
```

Now edit the file, adding the following and replacing `ENTER_SHORT_USER_NAME_HERE` with your short name:

```apacheconf
<Directory "/Users/ENTER_SHORT_USER_NAME_HERE/Sites/">
    AddLanguage en .en
    AddHandler cgi-script .cgi .php
    Options Indexes MultiViews FollowSymLinks ExecCGI
    AllowOverride None
    Require host localhost
</Directory>
```

### 8. Bounce the Server

```bash
sudo apachectl graceful
```

### 9. Visit `localhost`

1. Open a browser and point it at `localhost`, making sure the address bar uses `http` and not `https`. It should say, “It Works!”¹
2. Repoint your browser to `localhost/~YOUR_USERNAME`, where `YOUR_USERNAME` is your Mac’s short name. It should say “Index of /”

¹ `http://localhost/` and `http://127.0.0.1/` point to `/Library/WebServer/Documents`, while `http://localhost:8080/` and `http://127.0.0.1:8080/` point to `/usr/local/var/www`

---

## Notes

### Something Broken?

If something’s not working, retrace your steps. If you find a mistake, file an issue on GitHub.

### Access and Error Logs

It’s imperative that you be aware of access and error events thrown by the server in real time. The `access_log` and `error_log` files where these events are logged are in `/var/log/apache2`. Run the `tail` command on each file within two separate CLI windows:

```bash
tail -f /var/log/apache2/access_log
```

and

```bash
tail -f /var/log/apache2/error_log
```

---

## Stand up the Test App

1. Launch The Terminal.
2. Navigate to your `Sites` directory.
3. Clone the test app we’ll need from [https://bitbucket.org/code-warrior/web-app/src/master/](https://bitbucket.org/code-warrior/web-app/src/master/).
4. Follow it’s directions.
