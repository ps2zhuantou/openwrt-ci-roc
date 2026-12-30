#!/bin/bash
# 未签名 apk 安装开关（默认关闭），需在源码根目录、feeds install 之后运行
set -e

PM_CALL=feeds/luci/applications/luci-app-package-manager/root/usr/libexec/package-manager-call

if ! grep -q 'allow_untrusted' "$PM_CALL"; then
  sed -i '/\$cmd \$action "\$@" <\/dev\/null/i\
[ "$(uci -q get luci.main.allow_untrusted)" = 1 ] && case "$ipkg_bin $action $*" in "apk add "*/tmp/*.apk*) cmd="$cmd --allow-untrusted" ;; esac' "$PM_CALL"
fi
grep -q -- '--allow-untrusted' "$PM_CALL" || { echo "未签名 apk 补丁应用失败"; exit 1; }

mkdir -p files/www/luci-static/resources/view files/usr/share/luci/menu.d files/usr/share/rpcd/acl.d

cat > files/www/luci-static/resources/view/untrusted-apk.js <<'EOF'
'use strict';
'require view';
'require form';

return view.extend({
	render: function() {
		var m = new form.Map('luci', '未签名软件包');
		var s = m.section(form.NamedSection, 'main', 'core');
		var o = s.option(form.Flag, 'allow_untrusted', '允许上传安装未签名 apk',
			'仅在安装可信来源的包时开启，用完建议关闭。');
		o.default = '0';
		return m.render();
	}
});
EOF

cat > files/usr/share/luci/menu.d/luci-untrusted-apk.json <<'EOF'
{
  "admin/system/untrusted-apk": {
    "title": "未签名包开关",
    "order": 61,
    "action": { "type": "view", "path": "untrusted-apk" },
    "depends": { "acl": [ "luci-untrusted-apk" ] }
  }
}
EOF

cat > files/usr/share/rpcd/acl.d/luci-untrusted-apk.json <<'EOF'
{
  "luci-untrusted-apk": {
    "description": "Toggle untrusted apk install",
    "read": { "uci": [ "luci" ] },
    "write": { "uci": [ "luci" ] }
  }
}
EOF
echo "未签名 apk 开关已加入"
