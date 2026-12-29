-- Poses du corps sans animation mise en ligne : les mains et les pieds vont se poser sur des repères, et les suivent.
-- Seulement pour faire joli : aucune règle du jeu ne doit en dépendre.
local Poses = {}

local BASES = { RightHand = "RightUpperArm", LeftHand = "LeftUpperArm", RightFoot = "RightUpperLeg", LeftFoot = "LeftUpperLeg" }

-- Poses.prendre(player, { RightHand = repere, LeftHand = repere }) ; rend la fonction qui relâche.
function Poses.prendre(player: Player, reperes: { [string]: Attachment }): () -> ()
	local controles: { IKControl } = {}
	local perso = player.Character
	local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
	for bout, repere in reperes do
		local main, base = perso and perso:FindFirstChild(bout), perso and perso:FindFirstChild(BASES[bout])
		if humanoid and main and base then -- vieux corps à 6 membres : on joue sans la pose
			local ik = Instance.new("IKControl")
			ik.Type = Enum.IKControlType.Position
			ik.EndEffector = main
			ik.ChainRoot = base
			ik.Target = repere
			ik.SmoothTime = 0 -- le repère bouge avec un manège : aucun retard
			ik.Parent = humanoid
			table.insert(controles, ik)
		end
	end
	return function()
		for _, ik in controles do
			ik:Destroy()
		end
	end
end

return Poses
