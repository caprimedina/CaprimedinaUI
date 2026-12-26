-- Inicializa SavedVariables propio de CaprimedinaUI_Data (separado por servidor).
-- Todo lo recolectado (e importado desde nodes.lua) se guarda en:
--   WTF\Account\<CUENTA>\SavedVariables\CaprimedinaUI_Data.lua

if type(CaprimedinaGatherDB) ~= "table" then
    CaprimedinaGatherDB = {}
end
if type(CaprimedinaGatherDB.realms) ~= "table" then
    CaprimedinaGatherDB.realms = {}
end
