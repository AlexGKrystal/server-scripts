#!/bin/bash
# Usage: 
# ./clean-actionscheduler-tables.sh          # dry run
# ./clean-actionscheduler-tables.sh --live   # Will truncate and delete

LIVE=0; [[ "$1" == "--live" ]] && LIVE=1

mariadb -N -B -e "
  SELECT table_schema,
         LEFT(table_name, CHAR_LENGTH(table_name) - CHAR_LENGTH('actionscheduler_actions'))
  FROM information_schema.tables
  WHERE table_name LIKE '%actionscheduler\_actions'" |
while read -r db prefix; do
  logs="\`${prefix}actionscheduler_logs\`"
  actions="\`${prefix}actionscheduler_actions\`"
  if (( LIVE )); then
    echo "== $db (${prefix}) cleaning..."
    mariadb "$db" -e "TRUNCATE TABLE $logs;
                    DELETE FROM $actions WHERE status IN ('canceled','complete','failed');" </dev/null
  else
    echo "== $db (${prefix})"
    mariadb -N "$db" -e "SELECT CONCAT('  logs rows:         ', COUNT(*)) FROM $logs;
                       SELECT CONCAT('  actions to delete: ', COUNT(*)) FROM $actions
                       WHERE status IN ('canceled','complete','failed');" </dev/null
  fi
done
