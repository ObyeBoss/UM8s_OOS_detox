#!/system/bin/sh
#setenforce 0

P="$MODDIR/.patched"
rm -rf "$P"; mkdir -p "$P"
DOZE="/data/oplus/os/battery/doze_wl_local.xml"
ELSA="/data/oplus/os/bpm/sys_elsa_config_list.xml"
STARTUP_V3="/data/oplus/os/startup/sys_startup_v3_config_list.xml"
SYSCFG="/data/oplus/os/config/systemConfigList.xml"
STRIP="com.coloros.digitalwellbeing|com.coloros.familyguard|com.coloros.mcs|com.coloros.personalassistant|com.coloros.wallet|com.facebook.appmanager|com.facebook.katana|com.facebook.lite|com.facebook.mlite|com.facebook.orca|com.facebook.services|com.facebook.system|com.heytap.browser|com.heytap.health|com.heytap.htms|com.heytap.mcs|com.heytap.music|com.heytap.yoli|com.nearme.themestore|com.oplus.ebadge|com.oplus.engineercamera|com.oplus.engineermode|com.oplus.engineernetwork|com.oplus.healthservice|com.oplus.lfeh|com.oplus.logkit|com.oplus.olc|com.oplus.onetrace|com.oplus.postmanservice|com.oplus.powermonitor|com.oplus.qualityprotect|com.oplus.statistics.rom|com.oplus.stdid|com.oplus.stdsp|com.oplus.thirdkit|com.opposs.marketdemo1|com.opposs.marketdemo2|com.opposs.marketdemo7|com.qti.qcc"

bind_ro() {
  local src="$1" out="$2" ctx; [ -f "$src" ] && [ -s "$out" ] || return 0; chown "$(stat -c '%u:%g' "$src" 2>/dev/null)" "$out" 2>/dev/null; chmod "$(stat -c '%a' "$src" 2>/dev/null)" "$out" 2>/dev/null; ctx=$(ls -Z "$src" 2>/dev/null | awk '{print $1}'); [ -n "$ctx" ] && chcon "$ctx" "$out" 2>/dev/null; mount -o bind "$out" "$src" && mount -o remount,bind,ro "$src"
}

[ -f "$DOZE" ] && awk -v re="$STRIP|com.google.android.gms|com.google.android.gsf|com.heytap.cloud|com.heytap.market" 'BEGIN{gsub(/\./,"\\.",re); pat="<wl>("re")</wl>"} {gsub(pat,""); print}' "$DOZE" > "$P/doze_wl_local.xml" && bind_ro "$DOZE" "$P/doze_wl_local.xml"

[ -f "$ELSA" ] && awk -v re="$STRIP" 'BEGIN{gsub(/\./,"\\.",re); pat="(pkg|name)=\"("re")\""} /<(cpnService|whitePkg)[[:space:]]/&&$0~pat{next} {print}' "$ELSA" > "$P/sys_elsa_config_list.xml" && bind_ro "$ELSA" "$P/sys_elsa_config_list.xml"

[ -f "$SYSCFG" ] && awk -v re="$STRIP" 'BEGIN{gsub(/\./,"\\.",re); pat="(>("re")([:<.])|pkg=\"("re")\")"} /<(RemoveTaskFilterPkg|RemoveTaskFilterProcessNew|KillRestartServicePro|KillRestartServiceProNew|ProtectSelfWhiteList|ProtectSelfPolicy|appServiceRestrictedpProtectlist)/&&$0~pat{next} {gsub(/<SystemDumpHeapEnable>true<\/SystemDumpHeapEnable>/,"<SystemDumpHeapEnable>false</SystemDumpHeapEnable>"); print}' "$SYSCFG" > "$P/systemConfigList.xml" && bind_ro "$SYSCFG" "$P/systemConfigList.xml"

[ -f "$STARTUP_V3" ] && awk -v re="$STRIP" 'BEGIN{skip=0; gsub(/\./,"\\.",re); pat="\"("re")\""} skip{if($0~/<\/startup>/){skip=0}; next} /<prestart[[:space:]]/&&$0~pat{next} /<item[[:space:]]/&&$0~pat{next} /<startup[[:space:]]/&&$0~pat{if($0!~/(\/>|<\/startup>)/){skip=1}; next} {print}' "$STARTUP_V3" > "$P/sys_startup_v3_config_list.xml" && bind_ro "$STARTUP_V3" "$P/sys_startup_v3_config_list.xml"

for wl in /data/oplus/os/startup/autostart_white_list.txt /data/oplus/os/startup/associate_white_list.txt; do
  name="${wl##*/}"; [ -f "$wl" ] && awk -v re="$STRIP" 'BEGIN{gsub(/\./,"\\.",re); pat="^("re")$"} $0!~pat{print}' "$wl" > "$P/$name" && bind_ro "$wl" "$P/$name"
done

for bat in /data/oplus/os/battery/not_restrict.xml /data/oplus/os/battery/notify_whitelist.xml /data/oplus/os/battery/startinfo_white.xml; do
  name="${bat##*/}"; [ -f "$bat" ] && awk -v re="$STRIP" 'BEGIN{gsub(/\./,"\\.",re); pat="<p att=\"("re")\"[[:space:]]*/>"} {gsub(pat,""); print}' "$bat" > "$P/$name" && bind_ro "$bat" "$P/$name"
done
