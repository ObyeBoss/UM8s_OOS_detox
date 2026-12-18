#!/system/bin/sh
#setenforce 0

T="$MODDIR/.tmp"; mkdir -p "$T"

V3_STRIP="com.heytap.htms|com.heytap.mcs|com.coloros.mcs|com.heytap.tas|com.systen.tongjiqi|com.oplus.lfeh|com.oplus.logkit|com.oplus.engineermode|com.oplus.engineercamera|com.oplus.engineernetwork|com.oplus.healthservice|com.oplus.postmanservice|com.oplus.statistics.rom|com.oplus.olc|com.oplus.onetrace|com.oplus.powermonitor|com.oplus.stdid|com.oplus.stdsp|com.oplus.qualityprotect|com.qti.qcc|com.oplus.thirdkit|com.oplus.ebadge|com.oplus.aipaper|com.opposs.marketdemo1|com.opposs.marketdemo2|com.opposs.marketdemo7|com.oplus.earbuds.retaildemo|com.heytap.browser|com.heytap.reader|com.heytap.book|com.heytap.yoli|com.heytap.gamecenter|com.heytap.xgame|com.heytap.health|com.heytap.smarthome|com.heytap.music|com.nearme.gamecenter|com.nearme.instant.platform|com.nearme.instant.platfor|com.nearme.instant.card|com.nearme.themestore|com.oplus.themestore|com.coloros.personalassistant|com.coloros.digitalwellbeing|com.coloros.familyguard|com.coloros.wallet|com.facebook.services|com.facebook.appmanager|com.facebook.system|com.facebook.katana|com.facebook.orca|com.facebook.lite|com.facebook.mlite|com.tencent.mm"
STARTUP_V3="/data/oplus/os/startup/sys_startup_v3_config_list.xml"
[ -f "$STARTUP_V3" ] && awk -v re="$V3_STRIP" 'BEGIN{skip=0; gsub(/\./,"\\.",re); pat="\"("re")\""} skip{if($0~/<\/startup>/){skip=0}; next} /<prestart[[:space:]]/&&$0~pat{next} /<item[[:space:]]/&&$0~pat{next} /<startup[[:space:]]/&&$0~pat{if($0!~/(\/>|<\/startup>)/){skip=1}; next} {print}' "$STARTUP_V3" > "$T/v3.tmp" && cat "$T/v3.tmp" > "$STARTUP_V3"

for wl in /data/oplus/os/startup/autostart_white_list.txt /data/oplus/os/startup/associate_white_list.txt; do
  [ -f "$wl" ] && awk -v re="$V3_STRIP" 'BEGIN{gsub(/\./,"\\.",re); pat="^("re")$"} $0!~pat{print}' "$wl" > "$T/wl.tmp" && cat "$T/wl.tmp" > "$wl"
done

SYSCFG="/data/oplus/os/config/systemConfigList.xml"
[ -f "$SYSCFG" ] && awk '/<ProtectSelfWhiteList>com\.oplus\.postmanservice<\/ProtectSelfWhiteList>/{next} {gsub(/<SystemDumpHeapEnable>true<\/SystemDumpHeapEnable>/,"<SystemDumpHeapEnable>false</SystemDumpHeapEnable>"); print}' "$SYSCFG" > "$T/syscfg.tmp" && cat "$T/syscfg.tmp" > "$SYSCFG"

ELSA="/data/oplus/os/bpm/sys_elsa_config_list.xml"
[ -f "$ELSA" ] && awk '/<cpnService .*pkg="com\.heytap\.mcs"/{next} {print}' "$ELSA" > "$T/elsa.tmp" && cat "$T/elsa.tmp" > "$ELSA"

BAT_STRIP="com.heytap.htms|com.heytap.mcs|com.oplus.statistics.rom|com.oplus.postmanservice|com.oplus.olc|com.oplus.engineernetwork|com.oplus.logkit|com.oplus.onetrace|com.oplus.lfeh|com.oplus.powermonitor|com.oplus.stdid|com.oplus.stdsp|com.oplus.qualityprotect|com.qti.qcc|com.facebook.services|com.facebook.appmanager|com.facebook.system"
for bat in /data/oplus/os/battery/not_restrict.xml /data/oplus/os/battery/notify_whitelist.xml /data/oplus/os/battery/startinfo_white.xml; do
  [ -f "$bat" ] && awk -v re="$BAT_STRIP" 'BEGIN{gsub(/\./,"\\.",re); pat="<p att=\"("re")\"[[:space:]]*/>"} {gsub(pat,""); print}' "$bat" > "$T/bat.tmp" && cat "$T/bat.tmp" > "$bat"
done

rm -rf "$T"
