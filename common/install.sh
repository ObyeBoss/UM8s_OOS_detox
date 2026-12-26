# REPLACE_DIRS="/system/system_ext/app/NetworkHealthService"
# for dir in $REPLACE_DIRS; do
#   mkdir -p "$MODPATH$dir"; : > "$MODPATH$dir/.replace"; setfattr -n trusted.overlay.opaque -v y "$MODPATH$dir" 2>/dev/null
# done

SRC_HOSTS="$MODPATH/system/etc/hosts"
if [ -f "$SRC_HOSTS" ]; then
  TARGET_HOSTS=""
  for mod in /data/adb/modules/*; do
    [ -d "$mod" ] || continue; [ "$(basename "$mod")" = "$MODID" ] && continue; [ -f "$mod/disable" ] || [ -f "$mod/remove" ] && continue
    for candidate in "$mod/system/etc/hosts" "$mod/root/system/etc/hosts"; do
      if [ -f "$candidate" ]; then
        TARGET_HOSTS="$candidate"; break 2
      fi
    done
  done

  if [ -n "$TARGET_HOSTS" ]; then
    ui_print "- Found existing hosts module: $TARGET_HOSTS"
    ui_print "- Merging $MODID OPLUS telemetry tracking blocks to $TARGET_HOSTS hosts"
    sed -i "/^# BEGIN $MODID$/,/^# END $MODID$/d" "$TARGET_HOSTS"
    {
      echo ""
      echo "# BEGIN $MODID"
      grep -E '^0\.0\.0\.0[[:space:]]+' "$SRC_HOSTS" | while read -r line; do
        grep -qFx "$line" "$TARGET_HOSTS" || echo "$line"
      done
      echo "# END $MODID"
    } >> "$TARGET_HOSTS"
    rm -f "$SRC_HOSTS"
    [ "$(ls -A "$MODPATH/system/etc" 2>/dev/null)" ] || rmdir "$MODPATH/system/etc" 2>/dev/null
  fi
fi

SYSPROP="$MODPATH"/system.prop; PERPROP="$MODPATH"/persist.prop; POSTFS="$MODPATH"/post-fs-data.sh; SERV="$MODPATH"/service.sh

STATE="/data/adb/.${MODID}-state"
if [ ! -f "$STATE" ]; then
  ui_print "- Creating initial device settings backup"
  OOS_PKGS="com.heytap.htms com.heytap.mcs com.oplus.statistics.rom com.oplus.postmanservice com.oplus.olc com.oplus.engineernetwork com.oplus.logkit com.oplus.onetrace com.oplus.lfeh com.oplus.powermonitor com.oplus.stdid com.oplus.stdsp com.oplus.qualityprotect com.qti.qcc com.facebook.services com.facebook.appmanager com.facebook.system"
  GMS_SRVS="thunderbird.EmergencyLocationService thunderbird.EmergencyPersistentService health.tracking.api.ExercisePersistentService health.tracking.passive.init.PassivePersistentService ads.AdRequestBrokerService ads.measurement.GmpConversionTrackingBrokerService ads.social.GcmSchedulerWakeupService ads.identifier.service.AdvertisingIdNotificationService ads.identifier.service.AdvertisingIdService ads.jams.NegotiationService ads.cache.CacheBrokerService ads.settings.AdsSettingsActivityService ads.GservicesValueBrokerService ads.MobileAdsSettingManagerService ads.config.FlagsReceiver adid.service.AdIdProviderService adsidentity.service.AdServicesExtDataStorageService nearby.mediums.nearfieldcommunication.NfcAdvertisingService analytics.AnalyticsTaskService analytics.internal.PlayLogReportingService analytics.AnalyticsReceiver analytics.service.AnalyticsService analytics.AnalyticsService common.stats.net.contentprovider.NetworkUsageContentProvider common.stats.GmsCoreStatsService common.stats.StatsUploadService common.stats.net.NetworkReportService stats.PlatformStatsCollectorService stats.eastworld.EastworldService stats.service.DropBoxEntryAddedService stats.service.DropBoxEntryAddedReceiver stats.DropBoxEntryAddedService westworld.WestworldService tron.CollectionService tron.AlarmReceiver clearcut.debug.ClearcutDebugDumpService clearcut.uploader.QosUploaderService clearcut.service.ClearcutLoggerService measurement.service.MeasurementBrokerService measurement.PackageMeasurementService measurement.PackageMeasurementReceiver measurement.PackageMeasurementTaskService measurement.AppMeasurementService measurement.AppMeasurementJobService measurement.AppMeasurementReceiver feedback.OfflineReportSendTaskService feedback.FeedbackAsyncService feedback.LegacyBugReportService googlehelp.metrics.ReportBatchedMetricsGcmTaskService googlehelp.service.GoogleHelpService presencemanager.service.PresenceManagerPresenceReportService usagereporting.service.UsageReportingIntentService crash.service.CrashReportService romanesco.ContactsLoggerUploadService backup.stats.BackupStatsService backup.component.FullBackupJobLoggerService enpromo.PromoInternalPersistentService enpromo.PromoInternalService nearby.messages.debug.DebugPokeService chimera.container.logger.ExternalDebugLoggerService magictether.logging.DailyMetricsLoggerService herrevad.service.HerrevadAndroidService nearby.exposurenotification.WakeUpService personalsafety.service.SndDetectionService"
  OTHER_COMPS="com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.base.policy.services.ReportingPartialCollectionJobService com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.base.policy.services.StatusReportJobService com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.vanilla.bugreport.jobs.RemoteBugReportJobService com.google.mainline.telemetry/com.google.mainline.telemetry.TelemetryService"
  WL_DUMP=$(cmd deviceidle whitelist </dev/null 2>/dev/null)
  DIS_PKGS=$(pm list packages -d </dev/null 2>/dev/null)
  BUCKETS=$(am get-standby-bucket </dev/null 2>/dev/null)
  GMS_FILE="$TMPDIR/gms_pkg.dump"
  dumpsys package com.google.android.gms </dev/null > "$GMS_FILE" 2>/dev/null
  {
    for k in activity_starts_logging_enabled gps_automatic_logs_switch gps_debug_level ble_scan_always_enabled wifi_scan_always_enabled wifi_wakeup_enabled send_action_app_error; do
      echo "SETTING $k $(settings get global "$k" </dev/null 2>/dev/null)"
    done
    echo "SYS_SETTING oplus.minidump.log.count $(settings get system oplus.minidump.log.count </dev/null 2>/dev/null)"
    for deconf in "runtime_native/metrics.write-to-statsd" "wifi/abnormal_connection_failure_bugreport_enabled" "telephony/is_telephony_anomaly_report_enabled" "bluetooth/INIT_gd_hal_snoop_logger_socket" "bluetooth/INIT_gd_hal_snoop_logger_filtering" "odad/cobalt_trusted_logging_enabled" "odad/hummingbird_westworld_logging_enabled" "odad/log_classification_latency_westworld" "odad/westworld_logging" "odad/verbose_fa_v1_westworld_logging_enabled" "odad/enable_fa_stats_log_logging" "odad/log_error_model_id_westworld_enabled" "odad/log_model_id_westworld" "odad/log_model_version_westworld" "odad/moirai_additional_metrics_enabled" "odad/mismatch_metrics_v2_enabled" "systemui/notification_memory_logging_enabled"; do
      echo "DECONF $deconf $(cmd device_config get "${deconf%/*}" "${deconf#*/}" </dev/null 2>/dev/null)"
    done
    for pkg in $OOS_PKGS; do
      echo "$DIS_PKGS" | grep -qx "package:$pkg" || echo "PKG_ENABLE $pkg"
      b=$(echo "$BUCKETS" | awk -v p="$pkg:" '$1==p{print $2; exit}')
      [ -n "$b" ] && echo "BUCKET $pkg $b"
      OPS_OUT=$(cmd appops get --uid "$pkg" </dev/null 2>/dev/null)
      for op in RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND SCHEDULE_EXACT_ALARM WAKE_LOCK; do
        m=$(echo "$OPS_OUT" | awk -v o="$op" '$0 ~ o":" {gsub(/;.*/, "", $2); print $2; exit}')
        echo "APPOP $pkg $op ${m:-default}"
      done
      echo "$WL_DUMP" | grep -q "^system,$pkg," && echo "IDLE sys $pkg"
      echo "$WL_DUMP" | grep -q "^system-excidle,$pkg," && echo "IDLE exc $pkg"
      echo "$WL_DUMP" | grep -q "^user,$pkg," && echo "IDLE usr $pkg"
    done
    awk -v srvs="$GMS_SRVS" 'BEGIN{n=split(srvs,s," ")} /android\.permission\.(UWB_RANGING|health\..*): granted=true/{sub(/:.*/,"",$1); print "GMS_PERM com.google.android.gms "$1} {for(i=1;i<=n;i++){if(index($0,"com.google.android.gms/."s[i]))found[s[i]]=1}} END{for(i=1;i<=n;i++){if(!(s[i] in found))print "GMS_COMP com.google.android.gms/."s[i]}}' "$GMS_FILE" 2>/dev/null
    GMS_OPS=$(cmd appops get --uid com.google.android.gms </dev/null 2>/dev/null)
    for op in ACTIVITY_RECOGNITION BODY_SENSORS BODY_SENSORS_BACKGROUND RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND SCHEDULE_EXACT_ALARM WAKE_LOCK; do
      m=$(echo "$GMS_OPS" | awk -v o="$op" '$0 ~ o":" {gsub(/;.*/, "", $2); print $2; exit}')
      echo "GMS_APPOP com.google.android.gms $op ${m:-default}"
    done
    for gp in com.google.android.gms com.google.android.gsf; do
      b=$(echo "$BUCKETS" | awk -v p="$gp:" '$1==p{print $2; exit}')
      [ -n "$b" ] && echo "GMS_BUCKET $gp $b"
    done
    for deconf in "adservices/fledge_auction_server_enable_debug_reporting" "adservices/fledge_app_package_name_logging_enabled" "adservices/measurement_enable_source_debug_report" "adservices/Measurement__enable_aggregate_debug_reporting" "adservices/cobalt_logging_enabled" "adservices/cobalt_operational_logging_enabled" "adservices/Cobalt__enable_api_call_response_logging" "adservices/topics_cobalt_logging_enabled" "adservices/msmt_attribution_cobalt_logging_enabled" "adservices/msmt_reporting_cobalt_logging_enabled" "adservices/msmt_registration_cobalt_logging_enabled" "adservices/adservice_error_logging_enabled" "adservices/job_scheduling_logging_enabled" "adservices/fledge_auction_server_api_usage_metrics_enabled" "adservices/fledge_auction_server_key_fetch_metrics_enabled" "adservices/measurement_enable_app_package_name_logging" "adservices/measurement_enable_header_error_debug_report" "adservices/topics_epoch_job_battery_constraint_logging_enabled" "adservices/enable_logged_topic" "adservices/Measurement__enable_both_side_debug_keys_in_reports" "adservices/Measurement__enable_unbounded_reports_with_trigger_context_id" "adservices/fledge_auction_server_enabled_for_report_event" "adservices/fledge_auction_server_enabled_for_report_impression" "adservices/fledge_measurement_report_and_register_event_api_enabled" "aicore/AicLogging__enable_model_and_engine_reuse_logging" "aicore/AicErrorInfo__log_inference_error_details_to_westworld" "aicore/AicSafety__moirai_telemetry_enabled" "device_personalization_services/Captions__enable_clearcut_logging" "device_personalization_services/Captions__enable_feedback" "device_personalization_services/Overview__enable_pir_westworld_logging" "device_personalization_services/NowPlaying__ambient_music_enable_resource_download_logging" "device_personalization_services/Logging__enable_aiai_clearcut_logging" "device_personalization_services/Overview__enable_pir_clearcut_logging" "device_personalization_services/AutofillVC__enable_clearcut_log" "device_personalization_services/Autofill__smart_reply_private_logging_enabled" "device_personalization_services/PlatformLogging__enable_platform_logging" "device_personalization_services/PlatformLogging__enable_metric_wise_populations" "device_personalization_services/Brella__enable_westworld_logging_override" "device_personalization_services/Brella__enable_private_logger_in_pcs" "device_personalization_services/Brella__enable_cobalt_endorsement_options_in_private_logger" "device_personalization_services/StatsLog__active_users_logger_enabled" "device_personalization_services/SmartNotification__log_brella_metrics_by_private_logger" "device_personalization_services/SmartNotification__enable_feedback_manager" "device_personalization_services/SmartNotification__feedback_donation_data_v2_enabled" "device_personalization_services/Superpacks__use_logging_listener" "agent_understander/AgentUnderstander__enable_feedback" "on_device_personalization/fcp_enable_client_error_logging" "on_device_personalization/fcp_enable_background_jobs_logging" "on_device_personalization/odp_background_jobs_logging_enabled" "on_device_personalization/odp_enable_client_error_logging"; do
      echo "GMS_DECONF $deconf $(cmd device_config get "${deconf%/*}" "${deconf#*/}" </dev/null 2>/dev/null)"
    done
    for comp in $OTHER_COMPS; do
      echo "COMP $comp"
    done
  } > "$STATE"
  rm -f "$GMS_FILE"
fi

SPRING_XML="$MODPATH/system/system_ext/oplus/sys_spring_overscroller_config_list.xml"
START_XML="$MODPATH/system/system_ext/etc/sys_startingwindow_config_list.xml"
LAUNCH_XML="$MODPATH/system/system_ext/etc/app_launch_opt_list.xml"
ROTATE_XML="$MODPATH/system/system_ext/oplus/sys_video_rotate_white_list.xml"
WIFI_PAR_XML="$MODPATH/system/system_ext/etc/sys_wifi_par_config_list.xml"
WIFI_QOE_XML="$MODPATH/system/system_ext/etc/connectivity_wifi_qoe.xml"
WIFI_SA_XML="$MODPATH/system/system_ext/etc/connectivity_wifi_smartassistant.xml"
SMART5G_XML="$MODPATH/system/system_ext/etc/smart5g_config.xml"
META_AUDIO_XML="$MODPATH/system/system_ext/etc/Meta_Audio_Policy.xml"
SWAP_XML="$MODPATH/overlay/my_stock/etc/extension/sys_mm_swap_config.xml"
MEMCG_XML="$MODPATH/overlay/my_stock/etc/extension/sys_osense_memcg_config.xml"
MEM_XML="$MODPATH/overlay/my_stock/etc/extension/sys_osense_memory_config.xml"

append_csv_tag() {
  [ -f "$1" ] && [ -n "$3" ] || return 0
  awk -v tag="$2" -v pkgs="$3" 'BEGIN{n=split(pkgs,a," ");in_tag=0} {if(!in_tag&&index($0,tag))in_tag=1; if(in_tag){buf=buf $0 "\n"; if(index($0,"</")){add=""; for(i=1;i<=n;i++){p=a[i]; re=p; gsub(/\./,"\\.",re); if(p!=""&&buf!~("(^|[^A-Za-z0-9._])"re"([^A-Za-z0-9._]|$)"))add=add","p}; if(add!="")sub(/<\//,add"</",buf); printf"%s",buf; buf=""; in_tag=0}; next}; print} END{if(in_tag)printf"%s",buf}' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

append_elem_tag() {
  [ -f "$1" ] && [ -n "$3" ] || return 0
  awk -v tag="$2" -v pkgs="$3" 'BEGIN{n=split(pkgs,a," ");op="<"tag">";cl="</"tag">"} /<\/filter-conf>/{for(i=1;i<=n;i++){p=a[i];if(p!=""&&!(p in seen)){print"    "op p cl;seen[p]=1}};print;next} {if(index($0,op)){l=$0;sub(".*"op,"",l);sub(cl".*","",l);gsub(/^[ \t]+|[ \t]+$/,"",l);seen[l]=1};print}' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

append_meta_audio() {
  [ -f "$1" ] && [ -n "$3" ] || return 0
  awk -v sc="$2" -v pkgs="$3" -v voip="${4:-false}" 'BEGIN{n=split(pkgs,a," ")} /<\/filter-conf>/{for(i=1;i<=n;i++){p=a[i];if(p!=""&&!(p in seen)){print"    <MetaAudioItem>\n        <name>"p"</name>\n        <scene>"sc"</scene>\n        <denyFast>false</denyFast>\n        <voipApp>"voip"</voipApp>\n        <pos>0.0, 0.0, 0.0</pos>\n        <fadeInStyle>0</fadeInStyle>\n        <fadeOutStyle>0</fadeOutStyle>\n    </MetaAudioItem>";seen[p]=1}};print;next} /<name>/{l=$0;sub(/.*<name>/,"",l);sub(/<\/name>.*/,"",l);gsub(/^[ \t]+|[ \t]+$/,"",l);seen[l]=1} {print}' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# Package categories (|-separated)
PKGS_YT_ALT="app.revanced.android.youtube|org.schabi.newpipe"
PKGS_TG_ALT="org.thunderdog.challegram"
PKGS_MSG="com.whatsapp|org.telegram.messenger|$PKGS_TG_ALT"
PKGS_VOIP_ADD="org.telegram.messenger|$PKGS_TG_ALT|com.discord"
PKGS_MEDIA_ADD="com.spotify.music|com.netflix.mediaclient"
PKGS_IOBOOST_ADD="$PKGS_YT_ALT|org.telegram.messenger|$PKGS_TG_ALT|$PKGS_MEDIA_ADD"

STRIP_OTA="com.oplus.ota|com.oplus.sau"
STRIP_DOZE="com.android.vending|com.android.cellbroadcastreceiver|com.google.android.gms|com.google.android.gsf|com.google.android.feedback|com.heytap.browser|com.heytap.cloud|com.heytap.health|com.heytap.instant.platform|com.heytap.market|com.heytap.mcs|com.heytap.pictorial|com.heytap.smarthome|com.heytap.themestore|com.heytap.usercenter|com.coloros.browser|com.coloros.safecenter|com.nearme.browser|com.nearme.feedback1|com.nearme.gamecenter|com.nearme.instant.platform|com.nearme.statistics.rom|com.nearme.sync|com.oppo.usercenter|com.oppoex.afterservice|com.oplus.ebadge|com.oplus.matrix|com.oplus.romupdate|$STRIP_OTA|com.realmecomm.app|com.realmestore.app"
STRIP_RESTORE="com.oplus.thirdkt|com.oplus.themestore|com.heytap.market|com.heytap.themestore"
STRIP_OOMADJ="com.heytap.quicksearchbox|com.heytap.health|com.oplus.stdid"

OV="$MODPATH/overlay"
bump_ver() {
  [ -f "$1" ] || return 0
  awk '
    match($0, /<(version|versioncode)>[0-9]+<\/(version|versioncode)>/) {
      s=substr($0, RSTART, RLENGTH); v=s; gsub(/[^0-9]/,"",v); sub(/[0-9]+/, sprintf("%.0f", v+1), s)
      $0=substr($0,1,RSTART-1) s substr($0,RSTART+RLENGTH)
    }
    match($0, /version="[0-9]+"/) {
      s=substr($0, RSTART, RLENGTH); v=s; gsub(/[^0-9]/,"",v); sub(/[0-9]+/, sprintf("%.0f", v+1), s)
      $0=substr($0,1,RSTART-1) s substr($0,RSTART+RLENGTH)
    }
    {print}
  ' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}
pull_ov() {
  [ -f "$1" ] || return 1
  cp_ch -n "$1" "$OV$1"
  bump_ver "$OV$1"
  return 0
}
pull_sys() {
  [ -f "$1" ] || return 1
  cp_ch -n "$1" "$MODPATH/system$1"
  bump_ver "$MODPATH/system$1"
  return 0
}
set_kv() {
  local file="$1" key="$2" val="$3" sep="${4:-=}"
  [ -f "$file" ] || return 0
  awk -v k="$key" -v v="$val" -v s="$sep" '
    $0 ~ "^#?[[:space:]]*" k "[[:space:]]*=" { if (!done) { print k s v; done=1 }; next }
    { print }
    END { if (!done) print k s v }
  ' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
}

ui_print "- Patching OPLUS configs"

# --- my_ ---
f="/my_product/etc/extension/com.oplus.oplus-feature.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk '
    BEGIN {
      dis["oplus.software.logkit.ocloud.support"]=1
      dis["oplus.software.radio.vendor_diag"]=1
      dis["oplus.software.radio.mdlog_buffer_qdss_enable"]=1
      dis["oplus.software.radio.statslog_eap"]=1
      n=split("oplus.software.je_collect.disable|oplus.software.radio.disable_5g_nr_5gdump|oplus.software.bt.hcilog_disable|oplus.software.bt.iot_enablelogging_disable|oplus.software.bt.oidt_disable|oplus.software.bt.profile_tracker_disable|oplus.software.bt.rmtdevice_report_disable|oplus.software.bt.ssrdump_disable|oplus.software.bt.switchlog_disable|oplus.software.activity_pausing_resume_booster|oplus.software.starting_window_startup_booster|oplus.software.unlock.animation_exit_fast|oplus.software.scroll.animation_opt|oplus.software.wlan.5g_160M_softap|oplus.software.wlan.5g_boost_enable|oplus.software.wlan.p2p.5g160m|oplus.software.wlan.routerboost|oplus.software.wlan.softap_prio_5g", add, "|")
    }
    /<(unavailable-)?oplus-feature[[:space:]]/ {
      nm=$0; sub(/.*name="/,"",nm); sub(/".*/,"",nm); seen[nm]=1
      if (nm in dis) sub(/<oplus-feature /,"<unavailable-oplus-feature ")
      print; next
    }
    /<\/oplus-config>/ {
      for (i=1; i<=n; i++) if (!(add[i] in seen)) print "\t<oplus-feature name=\"" add[i] "\"/>"
      if (!("oplus.software.startup_statistics_upload" in seen)) print "\t<unavailable-oplus-feature name=\"oplus.software.startup_statistics_upload\"/>"
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/etc/Multimedia_Feedback_List.xml"
if pull_ov "$f"; then
  t="$OV$f"
  sed -i -e 's|<isOpen>true</isOpen>|<isOpen>false</isOpen>|g' \
         -e 's|<total\([A-Za-z]*\)Logs>[0-9][0-9]*</total\1Logs>|<total\1Logs>0</total\1Logs>|g' \
         -e 's|<per\([A-Za-z]*\)Logs>[0-9][0-9]*</per\1Logs>|<per\1Logs>0</per\1Logs>|g' "$t"
fi

f="/my_product/etc/refresh_rate_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v pkgs="$PKGS_TG_ALT" '
    BEGIN {n=split(pkgs,a,"|")}
    /package="org\.thunderdog\.challegram"/ {seen["org.thunderdog.challegram"]=1}
    /package="org\.telegram\.messenger"/ {print; for(i=1;i<=n;i++) if(a[i]!=""&&!(a[i] in seen)) {print "\t<item package=\"" a[i] "\" rateId=\"3-1-2-3\"/>"; seen[a[i]]=1}; next}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/etc/sys_dynamic_frame_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk '
    /package="com\.google\.android\.youtube"/ {in_yt=1}
    in_yt && /<\/special>/ {
      print; in_yt=0
      if (!seen_rv) {
        print "    <special package=\"app.revanced.android.youtube\">"
        print "        <item type=\"10002\" enable=\"true\" targetFramerate=\"120\" enableEndLowRate=\"true\" enableBreakAppRate60=\"false\" enableBreakAppRate90=\"false\" isWidespreadAnim=\"true\" enableActivityList=\"com.google.android.youtube.app.honeycomb.Shell$HomeActivity\" />"
        print "    </special>"
      }
      if (!seen_np) {
        print "    <special package=\"org.schabi.newpipe\">"
        print "        <item type=\"10002\" enable=\"true\" targetFramerate=\"120\" enableEndLowRate=\"true\" enableBreakAppRate60=\"false\" enableBreakAppRate90=\"false\" isWidespreadAnim=\"true\" />"
        print "    </special>"
      }
      next
    }
    /package="app\.revanced\.android\.youtube"/ {seen_rv=1}
    /package="org\.schabi\.newpipe"/ {seen_np=1}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/etc/sys_resolution_switch_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  grep -q 'package="com.oneplus.gallery"' "$t" || awk '/<switchop package="com\.coloros\.gallery3d"/{print; print "<switchop package=\"com.oneplus.gallery\" needkill=\"true\" />"; next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/etc/sysconfig/facebook_sysconfig.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk '/<(allow-in-power-save|allow-in-power-save-except-idle|hidden-api-whitelisted-app)[[:space:]]/ && /com\.facebook\./ && !/<!--/ {print "    <!-- " $0 " -->"; next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/etc/sysconfig/google.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk '/<(allow-in-power-save|allow-in-data-usage-save|allow-unthrottled-location|allow-ignore-location-settings)[[:space:]]/ && /package="com\.google\.android\.gms"/ && !/<!--/ {print "    <!-- " $0 " -->"; next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

# --- product & vendor ---
f="/product/etc/sysconfig/google.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '/<(allow-in-power-save|allow-in-data-usage-save|allow-unthrottled-location|allow-ignore-location-settings)[[:space:]]/ && /package="com\.google\.android\.gms"/ && !/<!--/ {print "    <!-- " $0 " -->"; next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/vendor/etc/mem_logger_config.xml"
if pull_sys "$f"; then
  sed -i 's|enable[[:space:]]*=[[:space:]]*"true"|enable = "false"|g' "$MODPATH/system$f"
fi

f="/vendor/etc/lowi.conf"
if pull_sys "$f"; then
  sed -i 's|^LOWI_LOG_LEVEL[[:space:]]*=.*|LOWI_LOG_LEVEL = 0|g' "$MODPATH/system$f"
fi

f="/vendor/etc/xtwifi.conf"
if pull_sys "$f"; then
  sed -i 's|^DEBUG_GLOBAL_LOG_LEVEL[[:space:]]*=.*|DEBUG_GLOBAL_LOG_LEVEL = 0|g' "$MODPATH/system$f"
fi

# --- odm ---
f="/odm/etc/gps.conf"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  for kv in \
    "XTRA_SERVER_QUERY=0" \
    "XTRA_SERVER_1=https://xtrapath1.izatcloud.net/xtra3grc.bin" \
    "XTRA_SERVER_2=https://xtrapath2.izatcloud.net/xtra3grc.bin" \
    "XTRA_SERVER_3=https://xtrapath3.izatcloud.net/xtra3grc.bin" \
    "XTRA_SERVER_4=https://ssl.gpsonextra.net/xtra3grc.bin" \
    "XTRA_SERVER_5=https://ssl.izatcloud.net/xtra3grc.bin" \
    "NTP_SERVER=time.grapheneos.org" \
    "NTP_SERVER_2=pool.ntp.org" \
    "NTP_SERVER_3=0.asia.pool.ntp.org" \
    "NTP_SERVER_4=1.asia.pool.ntp.org" \
    "NTP_SERVER_5=2.asia.pool.ntp.org" \
    "NTP_SERVER_6=3.asia.pool.ntp.org" \
    "NTP_SERVER_7=0.europe.pool.ntp.org" \
    "NTP_SERVER_8=1.europe.pool.ntp.org" \
    "NTP_SERVER_9=2.europe.pool.ntp.org" \
    "NTP_SERVER_10=3.europe.pool.ntp.org" \
    "INTERMEDIATE_POS=1" \
    "SUPL_VER=0x20000" \
    "SUPL_ES=1" \
    "SUPL_MODE=3" \
    "CAPABILITIES=0x37" \
    "SUPL_HOST=supl.grapheneos.org" \
    "SUPL_PORT=7275" \
    "XTRA_TEST_ENABLED=1" \
    "XTRA_THROTTLE_ENABLED=0" \
    "XTRA_SYSTEM_TIME_INJECT=1" \
    "XTRA_SOCK_KEEPALIVE=1" \
    "QXDM_LOG=0"; do
    set_kv "$t" "${kv%%=*}" "${kv#*=}" "="
  done
  for kv in \
    "DEBUG_LEVEL=0" \
    "LPP_PROFILE=15" \
    "POSITION_ASSISTED_CLOCK_ESTIMATOR_ENABLED=1" \
    "BUFFER_DIAG_LOGGING=0" \
    "LOC_DIAGIFACE_ENABLED=0"; do
    set_kv "$t" "${kv%%=*}" "${kv#*=}" " = "
  done
fi

f="/odm/etc/izat.conf"
if pull_sys "$f"; then
  set_kv "$MODPATH/system$f" "IZAT_DEBUG_LEVEL" "0" " = "
fi

f="/odm/etc/libnfc-nci.conf"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  set_kv "$t" "APPL_TRACE_LEVEL" "0x00" "="
  set_kv "$t" "PROTOCOL_TRACE_LEVEL" "0x00000000" "="
  set_kv "$t" "NFC_DEBUG_ENABLED" "0x00" "="
  set_kv "$t" "SCREEN_OFF_POWER_STATE" "2" "="
fi

for f in /odm/etc/wifi/cnss_diag.conf /odm/etc/wifi/cnss_diag_always_on.conf; do
  if pull_sys "$f"; then
    t="$MODPATH/system$f"
    for k in LOG_PATH_FLAG MAX_LOG_FILE_SIZE MAX_ARCHIVES MAX_PKTLOG_ARCHIVES MAX_LOG_BUFFER MAX_PKTLOG_BUFFER; do
      set_kv "$t" "$k" "0" " = "
    done
  fi
done

# --- system_ext ---
f="/system_ext/etc/criticallog_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i -e 's|<AddToCritical state="true"|<AddToCritical state="false"|g' \
         -e 's|<AddToDropBox state="true"|<AddToDropBox state="false"|g' \
         -e 's|<MiniDump state="true"|<MiniDump state="false"|g' \
         -e 's|\(<black_monitor[^>]*\)log="true"|\1log="false"|g' "$t"
fi

f="/system_ext/etc/eapwhitelist.xml"
if pull_sys "$f"; then
  sed -i 's|\(<whitelistConfig[^>]*\)enable="1"|\1enable="0"|g' "$MODPATH/system$f"
fi

f="/system_ext/etc/logserviceconfig.xml"
if pull_sys "$f"; then
  sed -i 's|\(<logConfig[^>]*\)enable="1"|\1enable="0"|g' "$MODPATH/system$f"
fi

f="/system_ext/etc/network_data_heartbeat_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '/<heartbeat_app[[:space:]]/{next} {gsub(/<heartbeat_enabled>true<\/heartbeat_enabled>/,"<heartbeat_enabled>false</heartbeat_enabled>"); print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/ocloudUploadPermission.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '/<path[[:space:]]+name="/{next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/smart5g_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i 's|ver_num = "8"|ver_num = "9"|' "$t"
  append_csv_tag "$t" "expblack" "app.revanced.android.youtube org.schabi.newpipe com.netflix.mediaclient"
fi

f="/system_ext/etc/sys_camera_optimize_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '
    BEGIN {n=split("com.google.vr.apps.ornament.app.lens.LensLauncherActivity|com.google.android.googlequicksearchbox.LensActivity|com.google.android.apps.lens.MainActivity|com.google.android.apps.wallet.barcode.scanner.BarcodeScannerActivity", cls, "|")}
    /<cls>/{l=$0; sub(/.*<cls>/,"",l); sub(/<\/cls>.*/,"",l); seen[l]=1}
    /<\/[a-zA-Z_]*>/ && !done && seen_cls { for(i=1;i<=n;i++) if(!(cls[i] in seen)) print "        <cls>" cls[i] "</cls>"; done=1 }
    /<cls>/{seen_cls=1}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/sys_network_policy_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '
    /<ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>/ {in_bg=1; if($0~/<\/ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>/){in_bg=0; print "    <ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>com.oplus.location,com.oplus.melody,com.coloros.oppopods,com.oneplus.twspods,com.heytap.uwbconnect,com.oplus.calendar,com.coloros.calendar,com.oplus.onet,com.coloros.securityguard,com.google.android.marvin.talkback,com.hp.android.printservice,com.google.android.apps.maps,com.google.android.apps.dynamite,com.microsoft.emmx,com.microsoft.teams,com.microsoft.windowsintune.companyportal,com.samsung.android.app.watchmanager,com.teslamotors.tesla,com.coulombtech,dji.mimo,com.ubercab.driver</ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>"}; next}
    in_bg {if($0~/<\/ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>/){in_bg=0; print "    <ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>com.oplus.location,com.oplus.melody,com.coloros.oppopods,com.oneplus.twspods,com.heytap.uwbconnect,com.oplus.calendar,com.coloros.calendar,com.oplus.onet,com.coloros.securityguard,com.google.android.marvin.talkback,com.hp.android.printservice,com.google.android.apps.maps,com.google.android.apps.dynamite,com.microsoft.emmx,com.microsoft.teams,com.microsoft.windowsintune.companyportal,com.samsung.android.app.watchmanager,com.teslamotors.tesla,com.coulombtech,dji.mimo,com.ubercab.driver</ALLOWED_NETWORK_WHILE_BACKGROUND_APPS>"}; next}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/sys_stability_bbds_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i -e 's|logswitch="true"|logswitch="false"|g' \
         -e 's|<BinderStacktraceDumpEnabled>true</BinderStacktraceDumpEnabled>|<BinderStacktraceDumpEnabled>false</BinderStacktraceDumpEnabled>|g' \
         -e 's|<doDumpSwitch>1</doDumpSwitch>|<doDumpSwitch>0</doDumpSwitch>|g' "$t"
fi

f="/system_ext/etc/sys_stability_binder_config.xml"
if pull_sys "$f"; then
  sed -i -e 's|<AnrLogEnhancementHelperDcsSwitch>true</AnrLogEnhancementHelperDcsSwitch>|<AnrLogEnhancementHelperDcsSwitch>false</AnrLogEnhancementHelperDcsSwitch>|g' \
         -e 's|<JeCollectSwitch>[0-9]*</JeCollectSwitch>|<JeCollectSwitch>255</JeCollectSwitch>|g' "$MODPATH/system$f"
fi

f="/system_ext/etc/sys_startingwindow_config_list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '
    /com\.oneplus\.gallery/{sg=1} /com\.oneplus\.deskclock/{sd=1} /net\.oneplus\.weather/{sw=1}
    /<\/filter-conf>/{
      if(!sg) print "    <quick_back_hot_launch_white>com.oneplus.gallery</quick_back_hot_launch_white>"
      if(!sd) print "    <i>com.oneplus.deskclock</i>"
      if(!sw) print "    <ap>net.oneplus.weather</ap>"
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/oplus/pms-default-local-list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '/<OPlusInstallAndUninstallReceivers>(com\.heytap\.market|com\.oplus\.(statistics\.rom|deepthinker))<\/OPlusInstallAndUninstallReceivers>/{next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/oplus/sys_pms_multiuser_third_preinstall.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '/<MultiUserInstallApp[^>]*>com\.facebook\.(appmanager|services|system)<\/MultiUserInstallApp>/{next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/oplus/sys_spring_overscroller_config_list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '
    /com\.google\.android\.googlequicksearchbox/{sg=1} /org\.thunderdog\.challegram/{st=1}
    /<\/filter-conf>/{
      if(!sg) print "<white_new>com.google.android.googlequicksearchbox</white_new>"
      if(!st) print "<white_new>org.thunderdog.challegram</white_new>"
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/oplus/sys_video_rotate_white_list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '
    BEGIN {n=split("com.google.android.youtube|app.revanced.android.youtube|org.schabi.newpipe|com.netflix.mediaclient|com.amazon.avod.thirdpartyclient|com.disney.disneyplus", add, "|")}
    /<white[[:space:]]+pkg="/{p=$0; sub(/.*pkg="/,"",p); sub(/".*/,"",p); seen[p]=1}
    /<\/filter-conf>/{for(i=1;i<=n;i++) if(!(add[i] in seen)) print "    <white pkg=\"" add[i] "\"/>"}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/LogTriggerModule.xml"
if pull_sys "$f"; then
  sed -i -e 's|enable="1"|enable="0"|g' -e 's|eapWhitelist="1"|eapWhitelist="0"|g' "$MODPATH/system$f"
fi

f="/system_ext/oplus/bsp_stability_theia_switch.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i -e 's#<\(commonAppCrashEvent\|commonAppAnrEvent\|pointEvent\|fdLeakRusEvent\|screenShotEvent\|bqErrorRusEvent\|crashboxMode\|anrReportFreqEnable\)>1</\1>#<\1>0</\1>#g' \
         -e 's#\(logtype\|triallogtype\|commlogtype\)="0x[0-9A-Fa-f]*"#\1="0x00000000"#g' "$t"
fi

f="/system_ext/oplus/sys_app_switch_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '
    /<match(App|Activity)Default>(com\.nearme\.statistics\.rom|com\.coloros\.otrace|com\.oplus\.(onetrace|statistics\.rom))<\/match(App|Activity)Default>/{next}
    /<matchRecentsAnimApp>com\.oneplus\.gallery<\/matchRecentsAnimApp>/{sg=1}
    /<matchRecentsAnimApp>com\.oneplus\.deskclock<\/matchRecentsAnimApp>/{sd=1}
    /<forbiddenAppRelaunch>com\.oneplus\.deskclock<\/forbiddenAppRelaunch>/{fd=1}
    /<forbiddenAppRelaunch>org\.thunderdog\.challegram<\/forbiddenAppRelaunch>/{ft=1}
    /<forbiddenPhoneAppRelaunch>com\.oneplus\.gallery<\/forbiddenPhoneAppRelaunch>/{pg=1}
    /<\/filter-conf>/{
      if(!sg) print "    <matchRecentsAnimApp>com.oneplus.gallery</matchRecentsAnimApp>"
      if(!sd) print "    <matchRecentsAnimApp>com.oneplus.deskclock</matchRecentsAnimApp>"
      if(!fd) print "    <forbiddenAppRelaunch>com.oneplus.deskclock</forbiddenAppRelaunch>"
      if(!ft) print "    <forbiddenAppRelaunch>org.thunderdog.challegram</forbiddenAppRelaunch>"
      if(!pg) print "    <forbiddenPhoneAppRelaunch>com.oneplus.gallery</forbiddenPhoneAppRelaunch>"
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/oplus/sys_deviceidle_whitelist.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk -v re="$STRIP_DOZE" '
    BEGIN{gsub(/\./,"\\.",re); pat="<wl>(" re ")</wl>"}
    $0~pat{next}
    /<wl>com\.oneplus\.deskclock<\/wl>/{has_dc=1}
    /<\/filter-conf>/{if(!has_dc) print "    <wl>com.oneplus.deskclock</wl>"}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/connectivity_wifi_smartassistant.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i 's|,com\.zzkko,|,|g' "$t"
  awk -v yt="$PKGS_YT_ALT" -v tg="org.telegram.messenger|$PKGS_TG_ALT" '
    BEGIN {gsub(/\|/,",",yt); gsub(/\|/,",",tg)}
    /com\.google\.android\.youtube/ && $0!~/app\.revanced\.android\.youtube/ {sub(/com\.google\.android\.youtube/,"com.google.android.youtube," yt)}
    /<\/SMART_ASSISTANT_SOCIAL_APP>/ && $0!~/org\.telegram\.messenger/ {sub(/<\/SMART_ASSISTANT_SOCIAL_APP>/,"," tg "</SMART_ASSISTANT_SOCIAL_APP>")}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/app_launch_opt_list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk '/<(a|c)>(com\.campmobile\.launcher|com\.waze|com\.digi\.portal\.mobdev\.android|com\.google\.android\.calendar)<\/(a|c)>/{next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
  append_elem_tag "$t" "a" "com.google.android.googlequicksearchbox app.revanced.android.youtube org.schabi.newpipe org.thunderdog.challegram com.netflix.mediaclient"
  append_elem_tag "$t" "c" "com.google.android.googlequicksearchbox app.revanced.android.youtube org.schabi.newpipe org.thunderdog.challegram com.netflix.mediaclient"
  append_elem_tag "$t" "o" "com.spotify.music com.google.android.apps.youtube.music"
fi

f="/system_ext/oplus/startup_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk -v pkgs="$OOS_PKGS" -v ota="$STRIP_OTA" '
    BEGIN {n=split(pkgs, bp, " "); gsub(/\./,"\\.",ota); ota_pat="<(AppServicesRestrictedDefaultProtect|bootpressue_core|jobtimeoutwhite)>(" ota ")</(AppServicesRestrictedDefaultProtect|bootpressue_core|jobtimeoutwhite)>"}
    $0~ota_pat{next}
    /<selfDevelopPre>com\.(nearme|heytap)\.<\/selfDevelopPre>/{print "    <!-- " $0 " -->"; next}
    /<AppServicesRestrictedDefaultProtect>(com\.nearme\.statistics\.rom|com\.coloros\.(securepay|familyguard)|com\.heytap\.(openid|market|browser|cloud|themestore)|com\.opos\.ads|com\.oplus\.(securepay|oscenter|thirdkit)|net\.oplus\.odm)<\/AppServicesRestrictedDefaultProtect>/{next}
    /<bootpressue_core>(com\.coloros\.(securepay|findmyphone))<\/bootpressue_core>/{next}
    /<AppRestrictedServiceControl>net\.oneplus\.weather#/{s_wx=1}
    /<AppServicesRestrictedDefaultProtect>com\.oneplus\.gallery<\/AppServicesRestrictedDefaultProtect>/{s_gal=1}
    /<bootpressue_core>com\.oneplus\.deskclock<\/bootpressue_core>/{s_dc=1}
    /<bootpressue_always_restrict_multi>/{l=$0; sub(/.*<bootpressue_always_restrict_multi>/,"",l); sub(/<\/bootpressue_always_restrict_multi>.*/,"",l); seen_bp[l]=1}
    /<\/filter-conf>/{
      if(!s_wx) print "    <AppRestrictedServiceControl>net.oneplus.weather#net.oneplus.weather</AppRestrictedServiceControl>"
      if(!s_gal) print "    <AppServicesRestrictedDefaultProtect>com.oneplus.gallery</AppServicesRestrictedDefaultProtect>"
      if(!s_dc) print "    <bootpressue_core>com.oneplus.deskclock</bootpressue_core>"
      for(i=1;i<=n;i++) if(bp[i]!=""&&!(bp[i] in seen_bp)) print "\t<bootpressue_always_restrict_multi>" bp[i] "</bootpressue_always_restrict_multi>"
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/oplus/sys_alarm_filterpackages_list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  awk -v pkgs="$OOS_PKGS" -v ds="$STRIP_OTA|com.oplus.romupdate|com.heytap.cloud|com.coloros.gallery3d" '
    BEGIN {n=split(pkgs, bp, " "); gsub(/\./,"\\.",ds); ds_pat="<(DeepSleepArray|PkgPlusWhiteArray)>(" ds ")[=/#]"}
    $0~ds_pat{next}
    /<PkgPlusWhiteArray>com\.heytap\.themestore#/{next}
    /<AlignWhiteArray>/{next}
    /<PkgWhiteArray>com\.oneplus\.deskclock<\/PkgWhiteArray>/{s_dc=1}
    /<NoWifiAlignBlackArray>/{l=$0; sub(/.*<NoWifiAlignBlackArray>/,"",l); sub(/<\/NoWifiAlignBlackArray>.*/,"",l); seen_nw[l]=1}
    /<\/filter-conf>/{
      if(!s_dc) print "    <PkgWhiteArray>com.oneplus.deskclock</PkgWhiteArray>"
      for(i=1;i<=n;i++) if(bp[i]!=""&&!(bp[i] in seen_nw)) print "    <NoWifiAlignBlackArray>" bp[i] "</NoWifiAlignBlackArray>"
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/system_ext/etc/sys_wifi_par_config_list.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  ALL_CC="AD,AE,AF,AG,AI,AL,AM,AO,AR,AS,AT,AU,AW,AZ,BA,BB,BD,BE,BF,BG,BH,BI,BJ,BM,BN,BO,BR,BS,BT,BW,BY,BZ,CA,CD,CF,CG,CH,CI,CK,CL,CM,CN,CO,CR,CU,CV,CY,CZ,DE,DJ,DK,DM,DO,DZ,EC,EE,EG,ER,ES,ET,FI,FJ,FM,FO,FR,GA,GB,GD,GE,GH,GI,GL,GM,GN,GQ,GR,GT,GU,GW,GY,HK,HN,HR,HT,HU,ID,IE,IL,IN,IQ,IR,IS,IT,JM,JO,JP,KE,KG,KH,KI,KM,KN,KP,KR,KW,KY,KZ,LA,LB,LC,LI,LK,LR,LS,LT,LU,LV,LY,MA,MC,MD,ME,MG,MH,MK,ML,MM,MN,MO,MP,MR,MS,MT,MU,MV,MW,MX,MY,MZ,NA,NC,NE,NG,NI,NL,NO,NP,NR,NZ,OM,PA,PE,PF,PG,PH,PK,PL,PR,PS,PT,PW,PY,QA,RO,RS,RU,RW,SA,SB,SC,SD,SE,SG,SI,SK,SL,SM,SN,SO,SR,SS,ST,SV,SY,SZ,TC,TD,TG,TH,TJ,TL,TM,TN,TO,TR,TT,TV,TW,TZ,UA,UG,US,UY,UZ,VA,VC,VE,VG,VI,VN,VU,WS,YE,ZA,ZM,ZW"
  awk '/<(INTERCONNECT_SCENE_LOG_ENABLE|MULTI_STA_CENTER_STATISTICS_REPORT_ENABLED|OPLUS_BASIC_WIFI_P2P_WFD_LOG_COLLECT_ENBALE|OPLUS_IOTCONNECT_LOG_ENABLE|OPLUS_P2P_EAP_LOG_COLLECT_ENBALE|RECORD_LOG_EVEN_PLATFORM_NOT_SUPPORT_SMARTMCC|SMARTMCC_LOG_ENABLE|WIFI_DISCON_DELAY_REPORT_ENABLE|WIFI_NSS_DOT_ENABLE)([[:space:]][^>]*)?>true<\//{sub(/>true<\//,">false</")} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
  sed -i -e 's|\(<SCAN_THROTTLE_FOR_BG_EXCEPTION_LIST_APPS>\)[^<]*|\11:60000|g' \
         -e 's|\(<SCAN_THROTTLE_FOR_WIFI_SCANNER>\)[^<]*|\11:30000|g' \
         -e 's|\(<P2P_LOG_FEEDBACK_SUPPORTED_COUNTEY_LISIT>\)[^<]*|\1|g' \
         -e 's|\(<SOFTAP_LOG_FEEDBACK_SUPPORTED_COUNTEY_LISIT>\)[^<]*|\1|g' \
         -e 's|\(<WIFI_MINIDUMP_LOG_FEEDBACK_SUPPORTED_COUNTEY_LISIT>\)[^<]*|\1|g' \
         -e "s|\(<OPLUS_BASIC_WIFI_CUSTOM_SOFTAP_DEFAULT_5GBAND_SUPPORTED_COUNTEY_LISIT>\)[^<]*|\1${ALL_CC}|g" \
         -e "s|\(<SOFTAP_5G160M_SUPPORTED_COUNTEY_LIST>\)[^<]*|\1${ALL_CC}|g" \
         -e "s|\(<SOFTAP_PRIO_5G_SUPPORTED_COUNTEY_LIST>\)[^<]*|\1${ALL_CC}|g" \
         -e "s|\(<STA_5G160M_SUPPORTED_COUNTEY_LIST>\)[^<]*|\1${ALL_CC}|g" "$t"
  append_csv_tag "$t" "<DYNAMIC_TDD_WHITE_LIST>" "app.revanced.android.youtube org.schabi.newpipe com.google.android.googlequicksearchbox com.instagram.android com.spotify.music com.whatsapp org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<INTERCONNECT_SCENE_VIDEO_APP_LIST>" "app.revanced.android.youtube org.schabi.newpipe com.netflix.mediaclient"
  append_csv_tag "$t" "<SMARTMCC_VIDEO_APP_LIST>" "app.revanced.android.youtube org.schabi.newpipe com.netflix.mediaclient"
  append_csv_tag "$t" "<MEDIABOOST_CACHE_VEDIO_APPS>" "app.revanced.android.youtube org.schabi.newpipe com.android.chrome com.instagram.android com.spotify.music com.whatsapp org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<MEDIABOOST_LOWLATENCY_ACTIVITYS>" "com.whatsapp.voipcalling.VoipActivityV2 org.telegram.ui.CallsActivity"
  append_csv_tag "$t" "<NETWORK_DUAL_STA_APPS_EXP>" "app.revanced.android.youtube org.schabi.newpipe com.android.chrome com.spotify.music org.thunderdog.challegram"
  append_csv_tag "$t" "<NETWORK_SKIP_DESTROY_SOCKET_APPS>" "com.spotify.music com.whatsapp com.whatsapp.w4b org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<NETWORK_SLA_APPS_EXP>" "com.google.android.youtube app.revanced.android.youtube org.schabi.newpipe com.netflix.mediaclient com.spotify.music org.thunderdog.challegram"
  append_csv_tag "$t" "<SLA_NETWORK_TCP_FAST_SWITCH_APPS>" "com.google.android.youtube app.revanced.android.youtube org.schabi.newpipe com.netflix.mediaclient com.spotify.music org.thunderdog.challegram"
  append_csv_tag "$t" "<SLA_NETWORK_UDP_FAST_SWITCH_APPS>" "com.google.android.youtube app.revanced.android.youtube org.schabi.newpipe com.netflix.mediaclient com.spotify.music org.thunderdog.challegram"
  append_csv_tag "$t" "<NETWORK_TCP_STATS_SKIP_APP_LIST>" "com.oneplus.gallery net.oneplus.weather"
  append_csv_tag "$t" "<OPLUS_POWER_DYNAMIC_BW_APP_WHITELIST>" "com.android.chrome com.instagram.android com.spotify.music com.whatsapp org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<OPLUS_WIFI_DYNAMIC_PKAT_FG_APP_LIST>" "app.revanced.android.youtube org.schabi.newpipe com.spotify.music org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<OPLUS_WIFI_LOW_POWER_TX_RATE_FG_APP_LIST>" "com.instagram.android com.spotify.music com.whatsapp org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<OPLUS_WIFI_SMART_ANTENNA_SWITCH_FG_APP_LIST>" "com.instagram.android com.spotify.music com.whatsapp org.telegram.messenger org.thunderdog.challegram"
  append_csv_tag "$t" "<WIFI_SMART_GEAR_APP_WHITE_LIST>" "com.android.chrome com.instagram.android com.spotify.music com.whatsapp org.telegram.messenger org.thunderdog.challegram"
fi

f="/system_ext/etc/gaia/bsp_exception_log_upload_config.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i -e 's|<dailyTotalSizeLimit>[0-9][0-9]*</dailyTotalSizeLimit>|<dailyTotalSizeLimit>0</dailyTotalSizeLimit>|g' \
         -e 's|dailyReportCountLimit="[0-9][0-9]*"|dailyReportCountLimit="0"|g' "$t"
fi

f="/system_ext/etc/Meta_Audio_Policy.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  append_meta_audio "$t" "4" "app.revanced.android.youtube org.schabi.newpipe" "false"
  append_meta_audio "$t" "4" "org.telegram.messenger org.thunderdog.challegram" "true"
fi

f="/system_ext/etc/connectivity_wifi_qoe.xml"
if pull_sys "$f"; then
  t="$MODPATH/system$f"
  sed -i -e 's|<!--\(com\.zipow\.videobox\.conference\.ui\.ZmConfActivity,\)-->|\1|g' \
         -e 's|<!--\(com\.microsoft\.skype\.teams\.views\.activities\.InCallActivity\)-->|\1|g' \
         -e 's|com\.whatsapp\.voipcalling\.VoipActivityV2$|com.whatsapp.voipcalling.VoipActivityV2,\n            org.telegram.ui.CallsActivity|' "$t"
  awk -v tgx="$PKGS_TG_ALT" -v yt="$PKGS_YT_ALT" '
    BEGIN {gsub(/\|/,",",tgx); gsub(/\|/,",",yt)}
    /org\.telegram\.messenger/ && $0!~/org\.thunderdog\.challegram/ {gsub(/org\.telegram\.messenger/,"org.telegram.messenger," tgx)}
    /com\.google\.android\.youtube/ && $0!~/app\.revanced\.android\.youtube/ {gsub(/com\.google\.android\.youtube/,"com.google.android.youtube," yt)}
    /com\.tencent\.nrc$/ {print $0 ",com.spotify.music"; next}
    /com\.autonavi\.minimap$/ {print $0 ",com.google.android.googlequicksearchbox,com.google.android.youtube," yt ",com.whatsapp,org.telegram.messenger," tgx ",com.android.chrome,com.instagram.android,com.netflix.mediaclient,com.spotify.music"; next}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/etc/vocalprominence-whitelist.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v pkgs="$PKGS_VOIP_ADD" '
    BEGIN {n=split(pkgs, add, "|")}
    /<name>/ {nm=$0; sub(/.*<name>/,"",nm); sub(/<\/name>.*/,"",nm); seen[nm]=1}
    /<\/vocalprominence-whitelist>/ {
      for (i=1; i<=n; i++) if (add[i]!=""&&!(add[i] in seen)) { print "        <name>" add[i] "</name>"; print "        <attribute>1</attribute>" }
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/vendor/etc/display_brightness_app_list.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v tg="$PKGS_TG_ALT" -v yt="$PKGS_YT_ALT" '
    BEGIN {nt=split(tg,ta,"|"); ny=split(yt,ya,"|")}
    /<app>org\.telegram\.messenger<\/app>/ {print; for(i=1;i<=nt;i++) if(ta[i]!=""&&!(ta[i] in seen)) print "            <app>" ta[i] "</app>"; next}
    /<app>com\.google\.android\.youtube<\/app>/ {print; for(i=1;i<=ny;i++) if(ya[i]!=""&&!(ya[i] in seen)) print "        <app>" ya[i] "</app>"; next}
    /<app>/{l=$0; sub(/.*<app>/,"",l); sub(/<\/app>.*/,"",l); seen[l]=1}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_product/vendor/etc/multimedia_display_trackpoint_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  sed -i -e 's|<enable>true</enable>|<enable>false</enable>|g' \
         -e 's|id="12002" enable="true"|id="12002" enable="false"|g' \
         -e 's|<logcapture enable="true">|<logcapture enable="false">|g' "$t"
fi

f="/my_region/etc/battery/sys_deviceidle_whitelist.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v re="$STRIP_DOZE" 'BEGIN{gsub(/\./,"\\.",re); pat="<wl>(" re ")</wl>"} $0~pat{next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

for f in /my_region/etc/oplus_carrier_config.xml /my_region/global/etc/extension/oplus_carrier_config.xml; do
  if pull_ov "$f"; then
    t="$OV$f"
    sed -i -e 's|<string name="gps\.supl_host">[^<]*</string>|<string name="gps.supl_host">supl.grapheneos.org</string>|g' \
           -e 's|<string name="gps\.supl_mode">[^<]*</string>|<string name="gps.supl_mode">3</string>|g' \
           -e 's|<string name="gps\.lpp_profile">[^<]*</string>|<string name="gps.lpp_profile">15</string>|g' \
           -e 's|<string name="gps\.a_glonass_pos_protocol_select">[^<]*</string>|<string name="gps.a_glonass_pos_protocol_select">15</string>|g' "$t"
  fi
done

for f in /my_product/cust/ROW/etc/extension/com.oplus.app-features.xml /my_region/etc/extension/com.oplus.app-features.xml /my_stock/etc/extension/com.oplus.app-features.xml; do
  if pull_ov "$f"; then
    t="$OV$f"
    sed -i -E -e 's#(name="(dft\.logkit\.(ostorage|feedback_server)_url|com\.oplus\.camera\.camera_log_unlock_login_url|com\.oplus\.dcs\.(tech|data)\.url)"[[:space:]]+args="String:)[^"]*"#\1"#g' \
              -e 's#(name="com\.oplusos\.sau\.popUpDialog"[[:space:]]+args="boolean:)true"#\1false"#g' "$t"
  fi
done

pull_ov "/my_stock/etc/extension/sys_mm_swap_config.xml"
pull_ov "/my_stock/etc/extension/sys_osense_memcg_config.xml"

f="/my_stock/etc/extension/sys_osense_feature_common_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  sed -i 's|name="DCSLog" type="bool" value="true"|name="DCSLog" type="bool" value="false"|g' "$t"
fi

f="/my_stock/etc/extension/sys_osense_memory_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v re="$STRIP_RESTORE" 'BEGIN{gsub(/\./,"\\.",re); pat="name=\"(" re ")\""} /<config name="restore_list"/{in_rl=1} in_rl&&/<\/config>/{in_rl=0} in_rl&&$0~pat{next} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_stock/etc/extension/sys_preload_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v pkgs="$PKGS_IOBOOST_ADD" '
    BEGIN {n=split(pkgs, add, "|")}
    {gsub(/dcsSwitch="true"/,"dcsSwitch=\"false\""); gsub(/<ioBoostSlot slot="20"\/>/,"<ioBoostSlot slot=\"30\"/>")}
    /<dynamicList[[:space:]]+pkg="com\.coloros\.gallery3d"/{print; l=$0; sub(/com\.coloros\.gallery3d/,"com.oneplus.gallery",l); print l; next}
    /<iopgpSystemPkg[[:space:]]+pkg="com\.coloros\.gallery3d"/{print; l=$0; sub(/com\.coloros\.gallery3d/,"com.oneplus.gallery",l); print l; next}
    /<ioBoostPkg[[:space:]]+pkg="com\.coloros\.gallery3d"/{print; l=$0; sub(/com\.coloros\.gallery3d/,"com.oneplus.gallery",l); print l; next}
    /<ioBoostPkg[[:space:]]+pkg="com\.google\.android\.youtube"/{print; for(i=1;i<=n;i++) if(add[i]!="") print "\t\t<ioBoostPkg pkg=\"" add[i] "\"/>"; next}
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_stock/etc/power_profile/sys_powermonitor_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  sed -i 's|<CanGetAndroidLog>true</CanGetAndroidLog>|<CanGetAndroidLog>false</CanGetAndroidLog>|g' "$t"
fi

f="/my_stock/etc/sys_oomadj_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  awk -v re="$STRIP_OOMADJ" -v pkgs="$PKGS_MSG" '
    BEGIN {n=split(pkgs,ma,"|"); gsub(/\./,"\\.",re); pat="pkg=\"(" re ")\""}
    $0~pat{next}
    /pkg="com\.tencent\.mm" proc="com\.tencent\.mm"/{
      print
      for (i=1; i<=n; i++) if (ma[i]!="") { l=$0; gsub(/com\.tencent\.mm/, ma[i], l); print l }
      next
    }
    {print}
  ' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

f="/my_stock/etc/ThermalServiceConfig/sys_thermal_config.xml"
if pull_ov "$f"; then
  t="$OV$f"
  sed -i -e 's|<is_upload_dcs>1</is_upload_dcs>|<is_upload_dcs>0</is_upload_dcs>|g' \
         -e 's|<is_upload_log>1</is_upload_log>|<is_upload_log>0</is_upload_log>|g' \
         -e 's|<is_upload_errlog>1</is_upload_errlog>|<is_upload_errlog>0</is_upload_errlog>|g' "$t"
  awk '/<is_capture_log>/{sc=1} /<is_record_history>/{sr=1} /<\/filter-conf>/{if(!sc) print "    <is_capture_log>0</is_capture_log>"; if(!sr) print "    <is_record_history>0</is_record_history>"} {print}' "$t" > "$t.tmp" && mv "$t.tmp" "$t"
fi

ui_print "- Populating OPLUS configs with user apps"
if command -v pm >/dev/null 2>&1; then
  USER_PKGS=$(pm list packages -3 2>/dev/null | sed 's/^package://' | tr -d '\r')
  USER_PKGS_SP=$(echo "$USER_PKGS" | tr '\n' ' ')
  IME_PKG=$(settings get secure default_input_method 2>/dev/null | cut -d/ -f1 | tr -d '\r')

  if [ -n "$USER_PKGS" ]; then
    if [ -f "$SPRING_XML" ]; then
      awk -v pkgs="$USER_PKGS_SP" 'BEGIN{n=split(pkgs,arr," ")} /<\/filter-conf>/{next} {print; if($0~/<white_new>/){l=$0; sub(/.*<white_new>/,"",l); sub(/[<^].*/,"",l); seen[l]=1}} END{for(i=1;i<=n;i++){p=arr[i]; if(p!=""&&!(p in seen)){print "<white_new>"p"</white_new>"; seen[p]=1}}; print "</filter-conf>"}' "$SPRING_XML" > "${SPRING_XML}.tmp" && mv "${SPRING_XML}.tmp" "$SPRING_XML"
    fi
    if [ -f "$START_XML" ]; then
      awk -v pkgs="$USER_PKGS_SP" 'BEGIN{n=split(pkgs,arr," ")} /<\/filter-conf>/{next} {print; if($0~/<(i|a|v)>/){l=$0; sub(/.*<(i|a|v)>/,"",l); sub(/[<\/].*/,"",l); seen[l]=1}} END{for(i=1;i<=n;i++){p=arr[i]; if(p!=""&&!(p in seen)){print "    <i>"p"</i>"; seen[p]=1}}; print "</filter-conf>"}' "$START_XML" > "${START_XML}.tmp" && mv "${START_XML}.tmp" "$START_XML"
    fi
    if [ -f "$LAUNCH_XML" ]; then
      append_elem_tag "$LAUNCH_XML" "a" "$USER_PKGS_SP"
      append_elem_tag "$LAUNCH_XML" "c" "$USER_PKGS_SP"
      [ -n "$IME_PKG" ] && append_elem_tag "$LAUNCH_XML" "n" "$IME_PKG"
    fi
    if [ -f "$SWAP_XML" ] && [ -n "$IME_PKG" ]; then
      awk -v ime="$IME_PKG" '/<\/noSwapPkgs>/{if(!seen)print"        <pkg name=\""ime"\"/>";print;next} /<pkg /{if(index($0,"\""ime"\""))seen=1} {print}' "$SWAP_XML" > "${SWAP_XML}.tmp" && mv "${SWAP_XML}.tmp" "$SWAP_XML"
    fi
    if [ -f "$MEMCG_XML" ] && [ -n "$IME_PKG" ]; then
      awk -v ime="$IME_PKG" '/<\/app_cgroups>/{if(!seen)print"\t\t<rule pkgName=\""ime"\" groupName=\"active\"/>";print;next} /<rule /{if(index($0,"\""ime"\""))seen=1} {print}' "$MEMCG_XML" > "${MEMCG_XML}.tmp" && mv "${MEMCG_XML}.tmp" "$MEMCG_XML"
    fi
    if [ -f "$MEM_XML" ] && [ -n "$IME_PKG" ]; then
      awk -v ime="$IME_PKG" '/<config name="noSwapAppList"/{in_blk=1} in_blk&&/<\/config>/{if(!seen)print"            <item name=\""ime"\"/>";in_blk=0;print;next} in_blk&&/<item /{if(index($0,"\""ime"\""))seen=1} {print}' "$MEM_XML" > "${MEM_XML}.tmp" && mv "${MEM_XML}.tmp" "$MEM_XML"
    fi

    if command -v abx2xml >/dev/null 2>&1 && [ -f /data/system/packages.xml ]; then
      CAT_LIST=$(abx2xml /data/system/packages.xml - 2>/dev/null | awk -v upkgs="$USER_PKGS_SP" 'BEGIN{n=split(upkgs,a," ");for(i=1;i<=n;i++)if(a[i]!="")is_u[a[i]]=1} /<package /&&/categoryHint="/{p=$0;sub(/.* name="/,"",p);sub(/".*/,"",p);if(p in is_u){c=$0;sub(/.* categoryHint="/,"",c);sub(/".*/,"",c);print c" "p}}')
      GAME_PKGS=$(echo "$CAT_LIST" | awk '$1==0{print $2}' | tr '\n' ' ')
      AUDIO_PKGS=$(echo "$CAT_LIST" | awk '$1==1{print $2}' | tr '\n' ' ')
      VIDEO_PKGS=$(echo "$CAT_LIST" | awk '$1==2{print $2}' | tr '\n' ' ')
      SOCIAL_PKGS=$(echo "$CAT_LIST" | awk '$1==4{print $2}' | tr '\n' ' ')
      NEWS_PKGS=$(echo "$CAT_LIST" | awk '$1==5{print $2}' | tr '\n' ' ')
      MAPS_PKGS=$(echo "$CAT_LIST" | awk '$1==6{print $2}' | tr '\n' ' ')

      if [ -n "$AUDIO_PKGS" ]; then
        append_elem_tag "$LAUNCH_XML" "o" "$AUDIO_PKGS"
        append_csv_tag "$WIFI_SA_XML" "<SMART_ASSISTANT_MUSIC_APP>" "$AUDIO_PKGS"
        for t in "<OPLUS_WIFI_DYNAMIC_PKAT_FG_APP_LIST>" "<OPLUS_WIFI_LOW_POWER_TX_RATE_FG_APP_LIST>" "<OPLUS_WIFI_SMART_ANTENNA_SWITCH_FG_APP_LIST>" "<MEDIABOOST_CACHE_VEDIO_APPS>" "<WIFI_SMART_GEAR_APP_WHITE_LIST>" "<DYNAMIC_TDD_WHITE_LIST>" "<OPLUS_POWER_DYNAMIC_BW_APP_WHITELIST>"; do
          append_csv_tag "$WIFI_PAR_XML" "$t" "$AUDIO_PKGS"
        done
        append_csv_tag "$WIFI_QOE_XML" 'type="network_scorer_white_list"' "$AUDIO_PKGS"
        append_csv_tag "$WIFI_QOE_XML" 'type="app_qoe_white_list"' "$AUDIO_PKGS"
        append_meta_audio "$META_AUDIO_XML" "2" "$AUDIO_PKGS"
      fi

      if [ -n "$VIDEO_PKGS" ]; then
        [ -f "$ROTATE_XML" ] && awk -v pkgs="$VIDEO_PKGS" 'BEGIN{n=split(pkgs,a," ")} /<\/filter-conf>/{for(i=1;i<=n;i++){p=a[i];if(p!=""&&!(p in seen)){print"    <white pkg=\""p"\"/>";seen[p]=1}};print;next} /<white /{l=$0;sub(/.*pkg="/,"",l);sub(/".*/,"",l);seen[l]=1} {print}' "$ROTATE_XML" > "${ROTATE_XML}.tmp" && mv "${ROTATE_XML}.tmp" "$ROTATE_XML"
        append_csv_tag "$WIFI_SA_XML" "<SMART_ASSISTANT_LONG_VIDEO_APP>" "$VIDEO_PKGS"
        for t in "<MEDIABOOST_CACHE_VEDIO_APPS>" "<INTERCONNECT_SCENE_VIDEO_APP_LIST>" "<SMARTMCC_VIDEO_APP_LIST>" "<DYNAMIC_TDD_WHITE_LIST>"; do
          append_csv_tag "$WIFI_PAR_XML" "$t" "$VIDEO_PKGS"
        done
        append_meta_audio "$META_AUDIO_XML" "4" "$VIDEO_PKGS"
      fi

      if [ -n "$SOCIAL_PKGS" ]; then
        append_csv_tag "$WIFI_SA_XML" "<SMART_ASSISTANT_SOCIAL_APP>" "$SOCIAL_PKGS"
        for t in "<OPLUS_WIFI_DYNAMIC_PKAT_FG_APP_LIST>" "<DYNAMIC_TDD_WHITE_LIST>"; do
          append_csv_tag "$WIFI_PAR_XML" "$t" "$SOCIAL_PKGS"
        done
      fi

      if [ -n "$GAME_PKGS" ]; then
        append_csv_tag "$WIFI_QOE_XML" 'type="game"' "$GAME_PKGS"
        for t in "<NETWORK_SLA_GAME_APPS_EXP>" "<NETWORK_DUAL_STA_DOWNLOAD_APPS>" "<MULTI_STA_CENTER_WHITELIST_GAMES>"; do
          append_csv_tag "$WIFI_PAR_XML" "$t" "$GAME_PKGS"
        done
        [ -f "$SMART5G_XML" ] && awk -v pkgs="$GAME_PKGS" 'BEGIN{n=split(pkgs,a," ")} /^[[:space:]]*game[[:space:]]*=/{line=$0;add="";for(i=1;i<=n;i++){p=a[i];if(p!=""&&line!~("(^|[^A-Za-z0-9._])"p"([^A-Za-z0-9._]|$)"))add=add","p};if(add!="")sub(/"[[:space:]]*$/,add"\"",line);print line;next} {print}' "$SMART5G_XML" > "${SMART5G_XML}.tmp" && mv "${SMART5G_XML}.tmp" "$SMART5G_XML"
      fi

      if [ -n "$NEWS_PKGS" ]; then
        append_csv_tag "$WIFI_SA_XML" "<SMART_ASSISTANT_NEWS_APP>" "$NEWS_PKGS"
        append_csv_tag "$WIFI_QOE_XML" 'type="network_scorer_white_list"' "$NEWS_PKGS"
        append_csv_tag "$WIFI_QOE_XML" 'type="app_qoe_white_list"' "$NEWS_PKGS"
        append_csv_tag "$WIFI_PAR_XML" "<OPLUS_WIFI_DYNAMIC_PKAT_FG_APP_LIST>" "$NEWS_PKGS"
      fi

      if [ -n "$MAPS_PKGS" ]; then
        append_csv_tag "$WIFI_SA_XML" "<SMART_ASSISTANT_TRAVEL_APP>" "$MAPS_PKGS"
        append_csv_tag "$WIFI_QOE_XML" 'type="app_qoe_white_list"' "$MAPS_PKGS"
        append_csv_tag "$WIFI_PAR_XML" "<OPLUS_WIFI_DYNAMIC_PKAT_FG_APP_LIST>" "$MAPS_PKGS"
        append_meta_audio "$META_AUDIO_XML" "11" "$MAPS_PKGS"
      fi
    fi
  fi
fi
