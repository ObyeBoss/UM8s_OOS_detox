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
  ui_print "- Capturing initial device settings parameters and app states"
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
if command -v pm >/dev/null 2>&1; then
  USER_PKGS=$(pm list packages -3 2>/dev/null | sed 's/^package://' | tr -d '\r')
  if [ -n "$USER_PKGS" ]; then
    if [ -f "$SPRING_XML" ]; then
      ui_print "- Adding user apps to OPLUS spring overscroller effect whitelist"
      awk -v pkgs="$USER_PKGS" 'BEGIN{n=split(pkgs,arr,"\n")} /<\/filter-conf>/{next} {print; if($0~/<white_new>/){l=$0; sub(/.*<white_new>/,"",l); sub(/[<^].*/,"",l); seen[l]=1}} END{for(i=1;i<=n;i++){p=arr[i]; if(p!=""&&!(p in seen)){print "<white_new>"p"</white_new>"; seen[p]=1}}; print "</filter-conf>"}' "$SPRING_XML" > "${SPRING_XML}.tmp" && mv "${SPRING_XML}.tmp" "$SPRING_XML"
    fi
    if [ -f "$START_XML" ]; then
      ui_print "- Adding user apps to OPLUS splash snapshot whitelist"
      awk -v pkgs="$USER_PKGS" 'BEGIN{n=split(pkgs,arr,"\n")} /<\/filter-conf>/{next} {print; if($0~/<(i|a|v)>/){l=$0; sub(/.*<(i|a|v)>/,"",l); sub(/[<\/].*/,"",l); seen[l]=1}} END{for(i=1;i<=n;i++){p=arr[i]; if(p!=""&&!(p in seen)){print "    <i>"p"</i>"; seen[p]=1}}; print "</filter-conf>"}' "$START_XML" > "${START_XML}.tmp" && mv "${START_XML}.tmp" "$START_XML"
    fi
  fi
fi

#{ ! $KSU && [ "$(echo "$MAGISK_VER" | awk -F- '{print $NF}')" != "delta" ] && [ "$(echo "$MAGISK_VER" | awk -F- '{print $NF}')" != "kitsune" ]; } && { sed -i -e "1i\\for part in $PARTITIONS; do\n  [ -d \"\$MODDIR/system\$part\" ] && mount -o bind \"\$MODDIR/system\$part\" \$part\ndone" "$POSTFS"; }