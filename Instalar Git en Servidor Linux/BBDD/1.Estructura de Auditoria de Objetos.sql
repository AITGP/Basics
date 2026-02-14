drop TRIGGER bmscore.trg_log_obj_changes;
drop table  bmsaudi.obj_changes_log;

CREATE TABLE bmsaudi.obj_changes_log (
   obj_owner      VARCHAR2(128),
   obj_name       VARCHAR2(128),
   obj_type       VARCHAR2(30),
   ddl_event      VARCHAR2(30),
   executed_by    VARCHAR2(30),
   host_machine   VARCHAR2(64),
   ip_address     VARCHAR2(64),
   os_user        VARCHAR2(64),
   module         VARCHAR2(64),
   sql_text       CLOB,
   modified_date  DATE
);

grant select, insert on bmsaudi.obj_changes_log to bmscore;
