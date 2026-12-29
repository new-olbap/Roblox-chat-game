-- Messages avec le serveur. Le premier mot dit quelle attraction est concernée.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Reseau = ReplicatedStorage.Reseau

local Liaison = {}
local ecoutes: { [string]: (...any) -> () } = {}

function Liaison.envoyer(nom: string, ...: any)
	(Reseau.Action :: RemoteEvent):FireServer(nom, ...)
end

-- Pour les effets du moment seulement. Un état qui dure passe par un attribut : ceux qui arrivent après le voient aussi.
function Liaison.ecouter(nom: string, f: (...any) -> ())
	assert(not ecoutes[nom], nom)
	ecoutes[nom] = f
end
(Reseau.Evenement :: RemoteEvent).OnClientEvent:Connect(function(nom, ...)
	local f = ecoutes[nom]
	if f then
		f(...)
	end
end)

return Liaison
