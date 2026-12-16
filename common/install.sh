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
    ui_print "- Merging $MODID telemetry blocks to $TARGET_HOSTS hosts"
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
  ui_print "- Capturing initial device settings parameters and app states"
  OOS_PKGS="com.heytap.htms com.heytap.mcs com.oplus.statistics.rom com.oplus.postmanservice com.oplus.olc com.oplus.engineernetwork com.oplus.logkit com.oplus.onetrace com.oplus.lfeh com.oplus.powermonitor com.oplus.stdid com.oplus.qualityprotect"
  GMS_SRVS="thunderbird.EmergencyLocationService thunderbird.EmergencyPersistentService health.tracking.api.ExercisePersistentService health.tracking.passive.init.PassivePersistentService ads.AdRequestBrokerService ads.measurement.GmpConversionTrackingBrokerService ads.social.GcmSchedulerWakeupService ads.identifier.service.AdvertisingIdNotificationService ads.identifier.service.AdvertisingIdService ads.jams.NegotiationService ads.cache.CacheBrokerService ads.settings.AdsSettingsActivityService ads.GservicesValueBrokerService ads.MobileAdsSettingManagerService ads.config.FlagsReceiver adid.service.AdIdProviderService adsidentity.service.AdServicesExtDataStorageService nearby.mediums.nearfieldcommunication.NfcAdvertisingService analytics.AnalyticsTaskService analytics.internal.PlayLogReportingService analytics.AnalyticsReceiver analytics.service.AnalyticsService analytics.AnalyticsService common.stats.net.contentprovider.NetworkUsageContentProvider common.stats.GmsCoreStatsService common.stats.StatsUploadService common.stats.net.NetworkReportService stats.PlatformStatsCollectorService stats.eastworld.EastworldService stats.service.DropBoxEntryAddedService stats.service.DropBoxEntryAddedReceiver stats.DropBoxEntryAddedService westworld.WestworldService tron.CollectionService tron.AlarmReceiver clearcut.debug.ClearcutDebugDumpService clearcut.uploader.QosUploaderService clearcut.service.ClearcutLoggerService measurement.service.MeasurementBrokerService measurement.PackageMeasurementService measurement.PackageMeasurementReceiver measurement.PackageMeasurementTaskService measurement.AppMeasurementService measurement.AppMeasurementJobService measurement.AppMeasurementReceiver feedback.OfflineReportSendTaskService feedback.FeedbackAsyncService feedback.LegacyBugReportService googlehelp.metrics.ReportBatchedMetricsGcmTaskService googlehelp.service.GoogleHelpService presencemanager.service.PresenceManagerPresenceReportService usagereporting.service.UsageReportingIntentService crash.service.CrashReportService romanesco.ContactsLoggerUploadService backup.stats.BackupStatsService backup.component.FullBackupJobLoggerService enpromo.PromoInternalPersistentService enpromo.PromoInternalService nearby.messages.debug.DebugPokeService chimera.container.logger.ExternalDebugLoggerService magictether.logging.DailyMetricsLoggerService herrevad.service.HerrevadAndroidService nearby.exposurenotification.WakeUpService personalsafety.service.SndDetectionService"
  OTHER_COMPS="com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.base.policy.services.ReportingPartialCollectionJobService com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.base.policy.services.StatusReportJobService com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.vanilla.bugreport.jobs.RemoteBugReportJobService com.google.mainline.telemetry/com.google.mainline.telemetry.TelemetryService"
  WL_DUMP=$(cmd deviceidle whitelist 2>/dev/null)
  GMS_DUMP=$(dumpsys package com.google.android.gms 2>/dev/null)
  {
    for k in activity_starts_logging_enabled gps_automatic_logs_switch gps_debug_level ble_scan_always_enabled wifi_scan_always_enabled wifi_wakeup_enabled send_action_app_error; do
      echo "SETTING $k $(settings get global "$k" 2>/dev/null)"
    done
    echo "SYS_SETTING oplus.minidump.log.count $(settings get system oplus.minidump.log.count 2>/dev/null)"
    for deconf in "runtime_native/metrics.write-to-statsd" "wifi/abnormal_connection_failure_bugreport_enabled" "telephony/is_telephony_anomaly_report_enabled" "odad/cobalt_trusted_logging_enabled" "odad/hummingbird_westworld_logging_enabled" "odad/log_classification_latency_westworld"; do
      echo "DECONF $deconf $(cmd device_config get "${deconf%/*}" "${deconf#*/}" 2>/dev/null)"
    done
    for pkg in $OOS_PKGS; do
      [ -z "$(pm list packages -d "$pkg" 2>/dev/null)" ] && echo "PKG_ENABLE $pkg"
      b=$(am get-standby-bucket "$pkg" 2>/dev/null | tr -dc '0-9')
      [ -n "$b" ] && echo "BUCKET $pkg $b"
      for op in RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND SCHEDULE_EXACT_ALARM WAKE_LOCK; do
        m=$(cmd appops get --uid "$pkg" "$op" 2>/dev/null | awk -v o="$op" '$0 ~ o":" {gsub(/;.*/, "", $2); print $2; exit}')
        echo "APPOP $pkg $op ${m:-default}"
      done
      echo "$WL_DUMP" | grep -q "^system,$pkg," && echo "IDLE sys $pkg"
      echo "$WL_DUMP" | grep -q "^system-excidle,$pkg," && echo "IDLE exc $pkg"
      echo "$WL_DUMP" | grep -q "^user,$pkg," && echo "IDLE usr $pkg"
    done
    for perm in android.permission.NEARBY_WIFI_DEVICES android.permission.UWB_RANGING $(echo "$GMS_DUMP" | awk '/android\.permission\.health\..*granted=true/{sub(/:.*/,""); print $1}'); do
      echo "$GMS_DUMP" | grep -q "$perm: granted=true" && echo "GMS_PERM com.google.android.gms $perm"
    done
    for op in ACTIVITY_RECOGNITION BODY_SENSORS BODY_SENSORS_BACKGROUND RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND SCHEDULE_EXACT_ALARM WAKE_LOCK; do
      m=$(cmd appops get --uid com.google.android.gms "$op" 2>/dev/null | awk -v o="$op" '$0 ~ o":" {gsub(/;.*/, "", $2); print $2; exit}')
      echo "GMS_APPOP com.google.android.gms $op ${m:-default}"
    done
    for gp in com.google.android.gms com.google.android.gsf; do
      b=$(am get-standby-bucket --user 0 "$gp" 2>/dev/null | tr -dc '0-9')
      [ -n "$b" ] && echo "GMS_BUCKET $gp $b"
    done
    for srv in $GMS_SRVS; do
      echo "$GMS_DUMP" | grep -q "com.google.android.gms/.$srv" || echo "GMS_COMP com.google.android.gms/.$srv"
    done
    for deconf in "adservices/fledge_auction_server_enable_debug_reporting" "adservices/fledge_app_package_name_logging_enabled" "adservices/measurement_enable_source_debug_report" "adservices/Measurement__enable_aggregate_debug_reporting" "aicore/AicLogging__enable_model_and_engine_reuse_logging" "device_personalization_services/Captions__enable_clearcut_logging" "device_personalization_services/Overview__enable_pir_westworld_logging" "device_personalization_services/NowPlaying__ambient_music_enable_resource_download_logging" "on_device_personalization/fcp_enable_client_error_logging"; do
      echo "GMS_DECONF $deconf $(cmd device_config get "${deconf%/*}" "${deconf#*/}" 2>/dev/null)"
    done
    for comp in $OTHER_COMPS; do
      echo "COMP $comp"
    done
  } > "$STATE"
fi

#{ ! $KSU && [ "$(echo "$MAGISK_VER" | awk -F- '{print $NF}')" != "delta" ] && [ "$(echo "$MAGISK_VER" | awk -F- '{print $NF}')" != "kitsune" ]; } && { sed -i -e "1i\\for part in $PARTITIONS; do\n  [ -d \"\$MODDIR/system\$part\" ] && mount -o bind \"\$MODDIR/system\$part\" \$part\ndone" "$POSTFS"; }