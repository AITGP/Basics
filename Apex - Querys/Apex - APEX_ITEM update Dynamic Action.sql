---Al tener apex item, normalmente se actualizan en el PROCESSING PROCESS En un Submit Page
BEGIN
    FOR i IN 1..APEX_APPLICATION.G_F01.COUNT LOOP
        APEX_APPLICATION.G_F01(i)---LOGICA
    END LOOP;
END LOOP;


--Sin embargo se puede actualizar por un Dynamic action con AJAX
--El evento que lo dispara, debe ejecutar un Javascript Code.
// Recolectar cada columna por separado en arreglos limpios
var rowids = [];
var checked = [];

$('[name="f01"]').each(function() { rowids.push($(this).val()); });
$('[name="f02"]:checked').each(function() { checked.push($(this).val()); }); // Solo los marcados


apex.server.process(
    "AJAX_NAME_PROCESS",
    {
        x01: JSON.stringify(rowids),
        x02: JSON.stringify(checked)
    },
    {
        success: function (pData) {
            apex.message.showPageSuccess("Actualizado correctamente");
        },
        error: function (pData) {
            var errorMsg = "Error al actualizar";
            if (pData.responseText) {
                errorMsg = pData.responseText;
            } else if (pData.message) {
                errorMsg = pData.message;
            }

            apex.message.showErrors([{
                type: "error",
                location: "page",
                message: errorMsg,
                unsafe: false
            }]);
        }
    }
);

---Y crear el AJAX process en la pagina -- PL/SQL
--Name: AJAX_NAME_PROCESS
DECLARE
    l_rowids    APEX_APPLICATION_GLOBAL.VC_ARR2;
    l_checked   APEX_APPLICATION_GLOBAL.VC_ARR2;
    l_aplica    varchar2(2);
BEGIN
    -- Deserializar los JSON enviados por x01, x02, x03, x04
    apex_json.parse(apex_application.g_x01);
    FOR i IN 1..apex_json.get_count(p_path => '.') LOOP
        l_rowids(i) := apex_json.get_varchar2(p_path => '[%d]', p0 => i);
    END LOOP;

    apex_json.parse(apex_application.g_x02);
    FOR i IN 1..apex_json.get_count(p_path => '.') LOOP
        l_checked(i) := apex_json.get_varchar2(p_path => '[%d]', p0 => i);
    END LOOP;

    -- Iterar sobre los elementos procesados
    FOR i IN 1..l_rowids.COUNT LOOP
            l_rowid := CHARTOROWID(l_rowids(i));
            -- Verificar si el ROWID actual está marcado en los checkboxes
            l_aplica := 'NO';
            FOR j IN 1..l_checked.COUNT LOOP
                IF l_checked(j) = l_rowids(i) THEN
                    l_aplica := 'SI';
                    EXIT;
                END IF;
            END LOOP;
            --LOGICA
    END LOOP;

    apex_json.initialize_output;
    apex_json.open_object;
    apex_json.write('status', 'SUCCESS');
    apex_json.write('message', 'Actualizado correctamente');
    apex_json.close_object;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20001, 'Error al actualizar: ' || SQLERRM);
END;


--Disfrute AJAX con Apex Item - sin tener que hacer submit page.