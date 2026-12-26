#!/system/bin/sh
#setenforce 0

P="$MODDIR/.patched"
rm -rf "$P"; mkdir -p "$P"
DOZE="/data/oplus/os/battery/doze_wl_local.xml"
ELSA="/data/oplus/os/bpm/sys_elsa_config_list.xml"
OGUARD="/data/oplus/os/bpm/sys_oguard_config_list.xml"
STARTUP_V3="/data/oplus/os/startup/sys_startup_v3_config_list.xml"
SYSCFG="/data/oplus/os/config/systemConfigList.xml"
STRIP="com.coloros.digitalwellbeing|com.coloros.personalassistant|com.heytap.browser|com.coloros.mcs|com.heytap.health|com.heytap.htms|com.heytap.mcs|com.heytap.music|com.oplus.themestore|com.oplus.engineercamera|com.oplus.engineermode|com.oplus.engineernetwork|com.oplus.healthservice|com.oplus.lfeh|com.oplus.logkit|com.oplus.olc|com.oplus.onetrace|com.oplus.postmanservice|com.oplus.powermonitor|com.oplus.qualityprotect|com.oplus.statistics.rom|com.oplus.stdid|com.oplus.stdsp|com.oplus.thirdkit|com.qti.qcc|com.oplus.crashbox"
STRIP_OTA="com.oplus.ota|com.oplus.sau"
STRIP_FB="com.facebook.appmanager|com.facebook.katana|com.facebook.lite|com.facebook.mlite|com.facebook.orca|com.facebook.services|com.facebook.system"

bind_ro() {
  local src="$1" out="$2" ctx; [ -f "$src" ] && [ -s "$out" ] || return 0; chown "$(stat -c '%u:%g' "$src" 2>/dev/null)" "$out" 2>/dev/null; chmod "$(stat -c '%a' "$src" 2>/dev/null)" "$out" 2>/dev/null; ctx=$(ls -Z "$src" 2>/dev/null | awk '{print $1}'); [ -n "$ctx" ] && chcon "$ctx" "$out" 2>/dev/null; mount -o bind "$out" "$src" && mount -o remount,bind,ro "$src"
}

[ -f "$DOZE" ] && awk -v re="$STRIP|$STRIP_FB|com.google.android.gms|com.google.android.gsf|com.android.vending|com.android.cellbroadcastreceiver|com.heytap.cloud|com.heytap.market" 'BEGIN{gsub(/\./,"\\.",re); pat="<wl>("re")</wl>"} {gsub(pat,""); print}' "$DOZE" > "$P/doze_wl_local.xml" && bind_ro "$DOZE" "$P/doze_wl_local.xml"

[ -f "$ELSA" ] && awk -v re="$STRIP|$STRIP_FB" -v prev="$STRIP" 'BEGIN{ns=split(prev,sp,"|"); for(i=1;i<=ns;i++) if(sp[i]!="") is_s[sp[i]]=1; s_hash=prev; gsub(/\|/,"#",s_hash); gsub(/\./,"\\.",re); pat="(pkg|name)=\"("re")\""} /<(cpnService|whitePkg)[[:space:]]/&&$0~pat{next} /<enableConfig[[:space:]]/{gsub(/releaseStatistic="true"/,"releaseStatistic=\"false\"")} /<pkgConfig[[:space:]]+category="1000000"/{nm=$0; sub(/.*name="/,"",nm); sub(/".*/,"",nm); m=split(nm,a,"#"); out=""; for(i=1;i<=m;i++) if(a[i]!=""&&!(a[i] in is_s)) out=(out==""?a[i]:out"#"a[i]); sub(/name="[^"]*"/,"name=\""out"\"")} /<pkgConfig[[:space:]]+category="400000"/{nm=$0; sub(/.*name="/,"",nm); sub(/".*/,"",nm); m=split(nm,a,"#"); for(i=1;i<=m;i++) if(a[i]!="") seen400[a[i]]=1} /<prevent[[:space:]]/{p=$0; sub(/.*pkg="/,"",p); sub(/".*/,"",p); seen_p[p]=1; if($0~/pkg="(com\.google\.android\.(gms|gsf)|com\.android\.vending)"/) gsub(/scene="110"/,"scene=\"111\"")} /<\/filter-conf>/{for(i=1;i<=ns;i++){if(sp[i]!=""&&!(sp[i] in seen_p)){print "    <prevent scene=\"111\" pkg=\""sp[i]"\" mask=\"1111111111\"/>"; seen_p[sp[i]]=1}}; add4=""; for(i=1;i<=ns;i++){if(sp[i]!=""&&!(sp[i] in seen400)) add4=(add4==""?sp[i]:add4"#"sp[i])}; if(add4!="") print "    <pkgConfig category=\"400000\" name=\""add4"\"/>"; if(s_hash!="") print "    <pkgConfig category=\"10000\" name=\""s_hash"\"/>"} {print}' "$ELSA" > "$P/sys_elsa_config_list.xml" && bind_ro "$ELSA" "$P/sys_elsa_config_list.xml"

[ -f "$OGUARD" ] && awk -v re="$STRIP|$STRIP_FB|com.heytap.cloud|com.heytap.market|com.oplus.aiunit|com.oplus.cosa|com.oplus.aimemory|com.oplus.safecenter" 'BEGIN{gsub(/\./,"\\.",re); pat="pkg=\"("re")\""} /<item[[:space:]]/&&$0~pat{gsub(/policy="[^"]*"/,"policy=\"G302\""); gsub(/couldExecuteActionRes="[^"]*"/,"couldExecuteActionRes=\"10010000000\""); if($0~/energyThreshold=/){gsub(/energyThreshold="[^"]*"/,"energyThreshold=\"10000000\"")}else{sub(/policy="/,"energyThreshold=\"10000000\" policy=\"")}} /<item[[:space:]]+pkg="(com\.google\.android\.(gms|gsf)|com\.android\.vending)"/{gsub(/energyThreshold="[^"]*"/,"energyThreshold=\"30000000\"")} /<sysAppCpuEnergyWhitelist/{gsub(/#com\.oplus\.obrain/,"")} {print} /<item[[:space:]]+pkg="com\.coloros\.gallery3d"/{l=$0;sub(/com\.coloros\.gallery3d/,"com.oneplus.gallery",l);print l} /<item[[:space:]]+pkg="com\.coloros\.oshare"/{l=$0;sub(/com\.coloros\.oshare/,"com.oneplus.oshare",l);print l}' "$OGUARD" > "$P/sys_oguard_config_list.xml" && bind_ro "$OGUARD" "$P/sys_oguard_config_list.xml"

[ -f "$SYSCFG" ] && awk -v re="$STRIP|$STRIP_FB" 'BEGIN{gsub(/\./,"\\.",re); pat="(>("re")([:<.])|pkg=\"("re")\")"} /<(RemoveTaskFilterPkg|RemoveTaskFilterProcessNew|KillRestartServicePro|KillRestartServiceProNew|ProtectSelfWhiteList|ProtectSelfPolicy|appServiceRestrictedpProtectlist)/&&$0~pat{next} {gsub(/<SystemDumpHeapEnable>true<\/SystemDumpHeapEnable>/,"<SystemDumpHeapEnable>false</SystemDumpHeapEnable>"); print}' "$SYSCFG" > "$P/systemConfigList.xml" && bind_ro "$SYSCFG" "$P/systemConfigList.xml"

[ -f "$STARTUP_V3" ] && awk -v re="$STRIP|$STRIP_FB|$STRIP_OTA|com.heytap.cloud|com.heytap.market|com.oplus.aiunit|com.oplus.cosa|com.oplus.aimemory|com.oplus.safecenter" 'BEGIN{skip=0; gsub(/\./,"\\.",re); pat="\"("re")\""} skip{if($0~/<\/startup>/){skip=0}; next} /<prestart[[:space:]]/&&$0~pat{next} /<item[[:space:]]/&&$0~pat{next} /<startup[[:space:]]/&&$0~pat{if($0!~/(\/>|<\/startup>)/){skip=1}; next} {print}' "$STARTUP_V3" > "$P/sys_startup_v3_config_list.xml" && bind_ro "$STARTUP_V3" "$P/sys_startup_v3_config_list.xml"

for wl in /data/oplus/os/startup/autostart_white_list.txt /data/oplus/os/startup/associate_white_list.txt; do
  name="${wl##*/}"; [ -f "$wl" ] && awk -v re="$STRIP|$STRIP_FB" 'BEGIN{gsub(/\./,"\\.",re); pat="^("re")$"} $0!~pat{print}' "$wl" > "$P/$name" && bind_ro "$wl" "$P/$name"
done

for bat in /data/oplus/os/battery/not_restrict.xml /data/oplus/os/battery/notify_whitelist.xml /data/oplus/os/battery/startinfo_white.xml; do
  name="${bat##*/}"; [ -f "$bat" ] && awk -v re="$STRIP|$STRIP_FB" 'BEGIN{gsub(/\./,"\\.",re); pat="<p att=\"("re")\"[[:space:]]*/>"} {gsub(pat,""); print}' "$bat" > "$P/$name" && bind_ro "$bat" "$P/$name"
done

[ -d "$MODDIR/overlay" ] && find "$MODDIR/overlay" -type f 2>/dev/null | while read -r f; do
  bind_ro "/${f#$MODDIR/overlay/}" "$f"
done
