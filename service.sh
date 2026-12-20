#!/system/bin/sh
resetprop -n --file "$MODDIR/persist.prop"

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 1
done

# postboot overrides
resetprop -p persist.sys.oplus.gps.intermediatePosReport enable; resetprop -p persist.sys.oplus.gps.intermediatePosAccThres 5000; resetprop -p persist.sys.oplus.wifi.fulldump.enable 0; resetprop -p persist.device_config.runtime_native.metrics.write-to-statsd false; resetprop -p persist.sys.log.user 0; resetprop -p persist.sys.doDump.Switch 0; resetprop sys.oplus.wifi.dump.enable 0; resetprop sys.oplus.wifi.dump.needupload 0; resetprop debug.sf.oplus_display_trace.enable 0; resetprop vendor.swvdec.log.level 0

sleep 3

#for spd in window_animation_scale transition_animation_scale animator_duration_scale; do
#  settings put global "$spd" 0.43
#done

# disable google discover -1 screen
#settings put secure assistant_screen_type 0
#settings put secure assistant_screen_type_left_enable 0

# log cleanup
rm -rf /mnt/oplus/op2/media/log/* /data/vendor/cam_alog/* /data/vendor/imslogs/* /data/vendor/tombstones/wifi/* /data/vendor/touch/touchHealthInfo.log /data/debugging/netconfig/* /data/persist_log/DCS/de/* /data/persist_log/DCS/en/* /data/persist_log/olc/* /data/persist_log/postman/* /data/persist_log/stamp/* /data/oppo/log/* /data/oplus/bsp_kevent/* /data/oplus/psw/powermonitor_backup/* /data/oplus/psw/powermonitor/power_data/* /data/oplus/os/bpm/history/* /data/user_de/0/com.oplus.statistics.rom/databases/* > /dev/null 2>&1

# wifi buff
cmd wifi force-country-code enabled US; cmd wifi set-verbose-logging disabled; echo "1" > /proc/sys/net/ipv4/tcp_window_scaling; echo "3" > /proc/sys/net/ipv4/tcp_fastopen; echo "300" > /proc/sys/net/ipv4/tcp_max_reordering; echo "0" > /proc/sys/net/ipv4/tcp_slow_start_after_idle; echo "1" > /proc/sys/net/ipv4/tcp_no_metrics_save; echo "19 3 45 3 2" > /sys/class/net/wlan0/unit_test_target
for cc in bbrv3 bbr3 bbr2 bbr; do
  grep -qw "$cc" /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null && { echo "$cc" > /proc/sys/net/ipv4/tcp_congestion_control; break; }
done

/system_ext/bin/oplus_system_debug binder_async_ux_enable; setprop persist.sys.oplus.f2fstune 1; /system_ext/bin/oplus_f2fs_ufs_tune.sh apply

# logging nop
diag_socket_log -k; diag_mdlog -k; setprop ctl.stop sensor_logger_qxdm_stop; setprop ctl.start sensor_logger_qxdm_stop; setprop ctl.stop wifidriverlog_always_on; /system_ext/bin/oplus_system_debug page_owner_disable; /system_ext/bin/oplus_system_debug fulldump_disable; echo "0 0 0 0" > /proc/sys/kernel/printk; echo "4 2 11 0" > /sys/class/net/wlan0/unit_test_target; echo "4 2 12 0" > /sys/class/net/wlan0/unit_test_target
for proc in bsp_kevent criticallog cnss_diag ostatsd ostats_pullerd ostats_tpd oplus_gaia "oplus.hardware.olc-2-0" oplus_kevent oplus_kevents opluscvtmanager opluscvttraced phoenix_log_manager vendor.ipacm-diag vendor.ss_ramdump vendor.qcc-vendor qccsyshal_aidl-service qccsyshal@1.2-service; do
  stop "$proc" >/dev/null 2>&1; setprop ctl.stop "$proc" >/dev/null 2>&1
done
for sys in /sys/kernel/tracing/tracing_on /sys/kernel/tracing/events/enable /sys/kernel/tracing/events/camera/cam_tracing_mark_write/enable /sys/kernel/tracing/events/camera/cam_log_debug/enable /sys/kernel/tracing/events/camera/cam_log_event/enable /sys/module/subsystem_restart/parameters/enable_ramdumps /sys/module/subsystem_restart/parameters/enable_mini_ramdumps /sys/module/qcom_ramdump/parameters/enable_dump_collection /sys/module/oplus_bsp_sched_ext/parameters/scx_debug /sys/module/oplus_bsp_dfr_ordump/parameters/debug_magic; do
  [ -w "$sys" ] && echo "0" > "$sys"
done
[ -w /sys/module/oplus_bsp_storage_io_metrics/parameters/proc_show_enabled ] && echo "N" > /sys/module/oplus_bsp_storage_io_metrics/parameters/proc_show_enabled
for inst in /sys/kernel/tracing/instances/*; do
  [ -d "$inst" ] || continue; echo "0" > "$inst/tracing_on"; echo "0" > "$inst/events/enable"
done
sleep 1
for proc in bsp_kevent criticallog cnss_diag ostatsd ostats_pullerd ostats_tpd oplus_gaia "oplus.hardware.olc-2-0" oplus_kevent opluscvtmanager opluscvttraced phoenix_log_manager qcc-vendor qccsyshal_aidl-service; do
  pgrep -x "$proc" >/dev/null && pkill -9 -x "$proc"
done
for stns in activity_starts_logging_enabled gps_automatic_logs_switch gps_debug_level ble_scan_always_enabled wifi_scan_always_enabled wifi_wakeup_enabled send_action_app_error; do
  settings put global "$stns" 0
done
settings put system oplus.minidump.log.count 0
for deconf in "runtime_native/metrics.write-to-statsd" "wifi/abnormal_connection_failure_bugreport_enabled" "telephony/is_telephony_anomaly_report_enabled" "bluetooth/INIT_gd_hal_snoop_logger_socket" "bluetooth/INIT_gd_hal_snoop_logger_filtering" "odad/cobalt_trusted_logging_enabled" "odad/hummingbird_westworld_logging_enabled" "odad/log_classification_latency_westworld" "odad/westworld_logging" "odad/verbose_fa_v1_westworld_logging_enabled" "odad/enable_fa_stats_log_logging" "odad/log_error_model_id_westworld_enabled" "odad/log_model_id_westworld" "odad/log_model_version_westworld" "odad/moirai_additional_metrics_enabled" "odad/mismatch_metrics_v2_enabled" "systemui/notification_memory_logging_enabled"; do
  cmd device_config override "${deconf%/*}" "${deconf#*/}" false 2>/dev/null || cmd device_config put "${deconf%/*}" "${deconf#*/}" false
done

# kernel
[ -w /proc/sys/vm/stat_interval ] && echo "10" > /proc/sys/vm/stat_interval
for kn in /sys/block/sd*/queue/iostats /proc/sys/vm/oom_dump_tasks /proc/sys/kernel/sched_schedstats /proc/oplus_storage/io_metrics/control/enable /proc/oplus_suspend_resume_debug/debug_on /proc/oplus_freqreq_monitor/fqm_dump_enable /proc/oplus_freqreq_monitor/fqm_enable; do
  [ -w "$kn" ] && echo "0" > "$kn"
done

# counter nop
[ -w /sys/class/kgsl/kgsl-3d0/perfcounter ] && echo "0" > /sys/class/kgsl/kgsl-3d0/perfcounter

# gatekept 23821 swappiness
P=/sys/module/oplus_bsp_zram_opt/parameters; echo "70" > $P/vm_swappiness_threshold1; echo "4096" > $P/swappiness_threshold1_size; echo "90" > $P/vm_swappiness_threshold2; echo "2048" > $P/swappiness_threshold2_size; echo "1" > $P/dynamic_direct_swappiness; echo "1200" > $P/dynamic_direct_swappiness_threshold

# oos/cos/qc bloat
for pkg in "com.heytap.htms" "com.heytap.mcs" "com.oplus.statistics.rom" "com.oplus.postmanservice" "com.oplus.olc" "com.oplus.engineernetwork" "com.oplus.logkit" "com.oplus.onetrace" "com.oplus.lfeh" "com.oplus.powermonitor" "com.oplus.stdid" "com.oplus.stdsp" "com.oplus.qualityprotect" "com.qti.qcc" "com.facebook.services" "com.facebook.appmanager" "com.facebook.system"; do
  am set-standby-bucket "$pkg" restricted; cmd appops set --uid "$pkg" RUN_IN_BACKGROUND ignore >/dev/null 2>&1; cmd appops set --uid "$pkg" RUN_ANY_IN_BACKGROUND ignore >/dev/null 2>&1; cmd appops set --uid "$pkg" SCHEDULE_EXACT_ALARM deny >/dev/null 2>&1; cmd appops set --uid "$pkg" WAKE_LOCK deny >/dev/null 2>&1; cmd deviceidle whitelist -"$pkg" >/dev/null 2>&1; cmd deviceidle sys-whitelist -"$pkg" >/dev/null 2>&1; cmd deviceidle except-idle-whitelist -"$pkg" >/dev/null 2>&1; pkill -9 -f "$pkg" > /dev/null 2>&1; pm disable-user --user 0 "$pkg" > /dev/null 2>&1
done

# aot speedup
for app in "com.oplus.camera" "com.android.cameraextensions" "com.android.systemui" "com.android.settings" "com.oneplus.gallery"; do
  cmd package compile -m speed "$app"
done

# google opt
sleep 25

gms_mods=0
for mod in /data/adb/modules/*; do
  [ -d "$mod" ] || continue; [ "$mod" = "$MODDIR" ] && continue; [ -f "$mod/disable" ] || [ -f "$mod/remove" ] && continue; [ -n "$(find "$mod" -type f \( -name '*.sh' -o -name '*.xml' \) -exec grep -lE 'com\.google\.android\.gms|com\.google\.android\.gsf' {} + 2>/dev/null)" ] && { gms_mods=1; break; }
done

if [ "$gms_mods" -eq 0 ]; then
  sed -i 's/^DETOXGMS=0$/DETOXGMS=1/' "$MODDIR/uninstall.sh" 2>/dev/null
  for perm in android.permission.UWB_RANGING $(dumpsys package com.google.android.gms | awk '/android\.permission\.health\..*granted=true/{sub(/:.*/,""); print $1}'); do
    pm revoke com.google.android.gms "$perm" >/dev/null 2>&1
  done

  # devices popup fix
  pm clear-permission-flags com.google.android.gms android.permission.ACCESS_LOCAL_NETWORK revoked-compat >/dev/null 2>&1
  pm grant com.google.android.gms android.permission.ACCESS_LOCAL_NETWORK >/dev/null 2>&1
  cmd appops set --uid com.google.android.gms ACCESS_LOCAL_NETWORK allow >/dev/null 2>&1

  for ops in ACTIVITY_RECOGNITION BODY_SENSORS BODY_SENSORS_BACKGROUND RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND; do
    cmd appops set --uid com.google.android.gms $ops ignore
  done
  cmd appops set --uid com.google.android.gms SCHEDULE_EXACT_ALARM deny; cmd appops set --uid com.google.android.gms WAKE_LOCK deny

  #am set-standby-bucket --user 0 com.google.android.gms rare; am set-standby-bucket --user 0 com.google.android.gsf rare

  for srv in thunderbird.EmergencyLocationService thunderbird.EmergencyPersistentService health.tracking.api.ExercisePersistentService health.tracking.passive.init.PassivePersistentService ads.AdRequestBrokerService ads.measurement.GmpConversionTrackingBrokerService ads.social.GcmSchedulerWakeupService ads.identifier.service.AdvertisingIdNotificationService ads.identifier.service.AdvertisingIdService ads.jams.NegotiationService ads.cache.CacheBrokerService ads.settings.AdsSettingsActivityService ads.GservicesValueBrokerService ads.MobileAdsSettingManagerService ads.config.FlagsReceiver adid.service.AdIdProviderService adsidentity.service.AdServicesExtDataStorageService nearby.mediums.nearfieldcommunication.NfcAdvertisingService analytics.AnalyticsTaskService analytics.internal.PlayLogReportingService analytics.AnalyticsReceiver analytics.service.AnalyticsService analytics.AnalyticsService common.stats.net.contentprovider.NetworkUsageContentProvider common.stats.GmsCoreStatsService common.stats.StatsUploadService common.stats.net.NetworkReportService stats.PlatformStatsCollectorService stats.eastworld.EastworldService stats.service.DropBoxEntryAddedService stats.service.DropBoxEntryAddedReceiver stats.DropBoxEntryAddedService westworld.WestworldService tron.CollectionService tron.AlarmReceiver clearcut.debug.ClearcutDebugDumpService clearcut.uploader.QosUploaderService clearcut.service.ClearcutLoggerService measurement.service.MeasurementBrokerService measurement.PackageMeasurementService measurement.PackageMeasurementReceiver measurement.PackageMeasurementTaskService measurement.AppMeasurementService measurement.AppMeasurementJobService measurement.AppMeasurementReceiver feedback.OfflineReportSendTaskService feedback.FeedbackAsyncService feedback.LegacyBugReportService googlehelp.metrics.ReportBatchedMetricsGcmTaskService googlehelp.service.GoogleHelpService presencemanager.service.PresenceManagerPresenceReportService usagereporting.service.UsageReportingIntentService crash.service.CrashReportService romanesco.ContactsLoggerUploadService backup.stats.BackupStatsService backup.component.FullBackupJobLoggerService enpromo.PromoInternalPersistentService enpromo.PromoInternalService nearby.messages.debug.DebugPokeService chimera.container.logger.ExternalDebugLoggerService magictether.logging.DailyMetricsLoggerService herrevad.service.HerrevadAndroidService nearby.exposurenotification.WakeUpService personalsafety.service.SndDetectionService; do
    pm disable com.google.android.gms/."$srv" >/dev/null 2>&1
  done

  for deconf in "adservices/fledge_auction_server_enable_debug_reporting" "adservices/fledge_app_package_name_logging_enabled" "adservices/measurement_enable_source_debug_report" "adservices/Measurement__enable_aggregate_debug_reporting" "adservices/cobalt_logging_enabled" "adservices/cobalt_operational_logging_enabled" "adservices/Cobalt__enable_api_call_response_logging" "adservices/topics_cobalt_logging_enabled" "adservices/msmt_attribution_cobalt_logging_enabled" "adservices/msmt_reporting_cobalt_logging_enabled" "adservices/msmt_registration_cobalt_logging_enabled" "adservices/adservice_error_logging_enabled" "adservices/job_scheduling_logging_enabled" "adservices/fledge_auction_server_api_usage_metrics_enabled" "adservices/fledge_auction_server_key_fetch_metrics_enabled" "adservices/measurement_enable_app_package_name_logging" "adservices/measurement_enable_header_error_debug_report" "adservices/topics_epoch_job_battery_constraint_logging_enabled" "adservices/enable_logged_topic" "adservices/Measurement__enable_both_side_debug_keys_in_reports" "adservices/Measurement__enable_unbounded_reports_with_trigger_context_id" "adservices/fledge_auction_server_enabled_for_report_event" "adservices/fledge_auction_server_enabled_for_report_impression" "adservices/fledge_measurement_report_and_register_event_api_enabled" "aicore/AicLogging__enable_model_and_engine_reuse_logging" "aicore/AicErrorInfo__log_inference_error_details_to_westworld" "aicore/AicSafety__moirai_telemetry_enabled" "device_personalization_services/Captions__enable_clearcut_logging" "device_personalization_services/Captions__enable_feedback" "device_personalization_services/Overview__enable_pir_westworld_logging" "device_personalization_services/NowPlaying__ambient_music_enable_resource_download_logging" "device_personalization_services/Logging__enable_aiai_clearcut_logging" "device_personalization_services/Overview__enable_pir_clearcut_logging" "device_personalization_services/AutofillVC__enable_clearcut_log" "device_personalization_services/Autofill__smart_reply_private_logging_enabled" "device_personalization_services/PlatformLogging__enable_platform_logging" "device_personalization_services/PlatformLogging__enable_metric_wise_populations" "device_personalization_services/Brella__enable_westworld_logging_override" "device_personalization_services/Brella__enable_private_logger_in_pcs" "device_personalization_services/Brella__enable_cobalt_endorsement_options_in_private_logger" "device_personalization_services/StatsLog__active_users_logger_enabled" "device_personalization_services/SmartNotification__log_brella_metrics_by_private_logger" "device_personalization_services/SmartNotification__enable_feedback_manager" "device_personalization_services/SmartNotification__feedback_donation_data_v2_enabled" "device_personalization_services/Superpacks__use_logging_listener" "agent_understander/AgentUnderstander__enable_feedback" "on_device_personalization/fcp_enable_client_error_logging" "on_device_personalization/fcp_enable_background_jobs_logging" "on_device_personalization/odp_background_jobs_logging_enabled" "on_device_personalization/odp_enable_client_error_logging"; do
    cmd device_config override "${deconf%/*}" "${deconf#*/}" false 2>/dev/null || cmd device_config put "${deconf%/*}" "${deconf#*/}" false
  done
fi

for comp in "com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.base.policy.services.ReportingPartialCollectionJobService" "com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.base.policy.services.StatusReportJobService" "com.google.android.apps.work.clouddpc/com.google.android.apps.work.clouddpc.vanilla.bugreport.jobs.RemoteBugReportJobService" "com.google.mainline.telemetry/com.google.mainline.telemetry.TelemetryService"; do
  pm disable "$comp" >/dev/null 2>&1
done

# override once again after fw resync
for pkg in "com.heytap.htms" "com.heytap.mcs" "com.oplus.statistics.rom" "com.oplus.postmanservice" "com.oplus.olc" "com.oplus.engineernetwork" "com.oplus.logkit" "com.oplus.onetrace" "com.oplus.lfeh" "com.oplus.powermonitor" "com.oplus.stdid" "com.oplus.stdsp" "com.oplus.qualityprotect" "com.qti.qcc" "com.facebook.services" "com.facebook.appmanager" "com.facebook.system"; do
  cmd deviceidle whitelist -"$pkg" >/dev/null 2>&1; cmd deviceidle sys-whitelist -"$pkg" >/dev/null 2>&1; cmd deviceidle except-idle-whitelist -"$pkg" >/dev/null 2>&1
done