CREATE OR REPLACE DIRECTORY 
BMS_EXP_SQL_PKS AS 
'/backup/git_respaldo/repositorio_sql/PAQUETES/';
CREATE OR REPLACE DIRECTORY 
BMS_EXP_SQL_PKB AS 
'/backup/git_respaldo/repositorio_sql/PAQUETES_BODY/';
CREATE OR REPLACE DIRECTORY 
BMS_EXP_SQL_PRD AS 
'/backup/git_respaldo/repositorio_sql/PROCEDURES/';
CREATE OR REPLACE DIRECTORY 
BMS_EXP_SQL_FUN AS 
'/backup/git_respaldo/repositorio_sql/FUNCTIONS/';
CREATE OR REPLACE DIRECTORY 
BMS_EXP_SQL_TRG AS 
'/backup/git_respaldo/repositorio_sql/TRIGGERS/';
CREATE OR REPLACE DIRECTORY 
BMS_EXP_SQL_OTR AS 
'/backup/git_respaldo/repositorio_sql/OTROS/';

GRANT READ, WRITE ON DIRECTORY BMS_EXP_SQL_PKS TO BMSAUDI;
GRANT READ, WRITE ON DIRECTORY BMS_EXP_SQL_PKB TO BMSAUDI;
GRANT READ, WRITE ON DIRECTORY BMS_EXP_SQL_PRD TO BMSAUDI;
GRANT READ, WRITE ON DIRECTORY BMS_EXP_SQL_FUN TO BMSAUDI;
GRANT READ, WRITE ON DIRECTORY BMS_EXP_SQL_TRG TO BMSAUDI;
GRANT READ, WRITE ON DIRECTORY BMS_EXP_SQL_OTR TO BMSAUDI;


GRANT SELECT ON  sys.all_source TO TU_USUARIO;
GRANT SELECT ON SYS.DBA_SOURCE TO TU_USUARIO;

CREATE OR REPLACE EDITIONABLE PROCEDURE BMSAUDI.BMS_OBJETOS_BBD_SQL(P_OBJECTTYPE VARCHAR2 DEFAULT NULL, P_NAME VARCHAR2 DEFAULT NULL) AS
    CURSOR c_objetos IS
        SELECT owner, name, type
        FROM sys.dba_source
        WHERE owner IN ( 'ECOOPDESA','COOPVISOR')
        AND TYPE NOT IN ('TYPE','JAVA SOURCE') 
        AND (UPPER(TYPE) = P_OBJECTTYPE OR P_OBJECTTYPE IS NULL)
        AND (UPPER(NAME) = P_NAME OR P_NAME IS NULL )
        GROUP BY owner, name, type
        ORDER BY type, name;

    l_file   UTL_FILE.file_type;
    l_line   VARCHAR2(32767);
    l_dir    VARCHAR2(200);
    l_fname  VARCHAR2(200);
BEGIN
    FOR r IN c_objetos LOOP
        -- Elegir carpeta según el tipo
        l_dir :=
            CASE r.type
                WHEN 'PACKAGE'        THEN 'BMS_EXP_SQL_PKS'
                WHEN 'PACKAGE BODY'   THEN 'BMS_EXP_SQL_PKB'
                WHEN 'PROCEDURE'      THEN 'BMS_EXP_SQL_PRD'
                WHEN 'FUNCTION'       THEN 'BMS_EXP_SQL_FUN'
                WHEN 'TRIGGER'        THEN 'BMS_EXP_SQL_TRG'
                ELSE 'BMS_EXP_SQL_OTR'
            END;

        -- Nombre de archivo
        l_fname := r.owner||'_'||r.name || '.sql';
        --dbms_output.put_line('l_fname - '||l_fname);
        -- Abrir archivo en la subcarpeta (ejemplo: /opt/oracle/repositorio_sql/PAQUETES/NOMBRE.sql)
        l_file := UTL_FILE.fopen(l_dir,  l_fname, 'w', 32767);

        -- Escribir encabezado
        UTL_FILE.put_line(l_file, '-- Export de ' || r.type || ' ' || r.name);
        if P_NAME is not null then
            UTL_FILE.put_line(l_file, '-- Modificado por ' ||sys_context('USERENV','OS_USER')||' '|| sys_context('USERENV','SESSION_USER') ||' '||sys_context('USERENV','HOST')||' '||sys_context('USERENV','IP_ADDRESS'));
        end if;
        UTL_FILE.put_line(l_file, 'CREATE OR REPLACE ');

        -- Escribir el contenido del objeto
        FOR src IN (
            SELECT text
            FROM sys.dba_source
            WHERE owner = r.owner
              AND name  = r.name
              AND type  = r.type
            ORDER BY line
        ) LOOP
            UTL_FILE.put_line(l_file, src.text);
        END LOOP;

        -- Cerrar archivo
        UTL_FILE.fclose(l_file);
        COMMIT;
    END LOOP;
END;

GRANT EXECUTE ON ECOOPAUDITORIA.BMS_OBJETOS_BBD_SQL TO ECOOPDESA;


CREATE OR REPLACE EDITIONABLE TRIGGER ECOOPDESA.TRG_LOG_OBJ_CHANGES
AFTER ALTER OR CREATE OR DROP
ON ECOOPDESA.SCHEMA
DECLARE
    sql_text   DBMS_STANDARD.ora_name_list_t;
    n   PLS_INTEGER;
    v_stmt clob;
BEGIN
    n := ora_sql_txt(sql_text);
 
FOR i IN 1..n LOOP
    v_stmt := v_stmt || sql_text(i);
END LOOP;

   INSERT INTO ecoopauditoria.obj_changes_log (
      obj_owner,
      obj_name,
      obj_type,
      ddl_event,
      executed_by,
      host_machine,
      ip_address,
      os_user,
      module,
      sql_text,
      modified_date
   )
   VALUES (
      ora_dict_obj_owner,
      ora_dict_obj_name,
      ora_dict_obj_type,
      ora_sysevent,
      sys_context('USERENV','SESSION_USER'),
      sys_context('USERENV','HOST'),
      sys_context('USERENV','IP_ADDRESS'),
      sys_context('USERENV','OS_USER'),
      sys_context('USERENV','MODULE'),
      v_stmt,--v_sql,
      SYSDATE
   );
   IF ora_sysevent = 'CREATE' then
        ECOOPAUDITORIA.BMS_OBJETOS_BBD_SQL(ora_dict_obj_type, ora_dict_obj_name);
   end if;   
END;


---JOB PARA EJECUTAR RESPALDO AUTOMATICO


GRANT CREATE EXTERNAL JOB TO ECOOPAUDITORIA;

BEGIN
  DBMS_SCHEDULER.create_job(
    job_name        => 'ECOOPAUDITORIA.EJECUTAR_GIT_RESPALDO',
    job_type        => 'EXECUTABLE',
    job_action      => '/backup/git_respaldo/git_respaldo.sh',
    number_of_arguments => 0,
    enabled         => FALSE,
    auto_drop       => FALSE
  );

  -- habilitar el job
  DBMS_SCHEDULER.enable('ECOOPAUDITORIA.EJECUTAR_GIT_RESPALDO');
END;

