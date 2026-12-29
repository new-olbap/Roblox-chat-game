-- Fabrique FeteForaine.rbxl (carte + scripts) et apercu.json.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local rbx = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum, UDim2 = rbx.Instance, rbx.CFrame, rbx.Vector3, rbx.Color3, rbx.Enum, rbx.UDim2
local V, A = Vector3.new, CFrame.Angles
local pi = math.pi
-- CFrame.lookAt de Lune 0.10.4 se trompe d'orientation : calcul refait ici.
local function viser(a,b)
	local dos=(a-b).Unit;local haut=math.abs(dos.Y)>.999 and V(0,0,1) or V(0,1,0)
	local droite=haut:Cross(dos).Unit
	return CFrame.fromMatrix(a,droite,dos:Cross(droite),dos)
end
for _,d in {V(0,1,0),V(3,4,0),V(0,3,4),V(-2,1,5)} do assert(((viser(V(0,0,0),d)*CFrame.new(0,0,-1)).Position-d.Unit).Magnitude<1e-4) end
assert(((A(0,pi/2,0)*CFrame.new(0,0,-1)).Position-V(-1,0,0)).Magnitude<1e-4 and ((A(pi/2,0,0)*CFrame.new(0,0,-1)).Position-V(0,1,0)).Magnitude<1e-4 and ((A(0,0,pi/2)*CFrame.new(1,0,0)).Position-V(0,1,0)).Magnitude<1e-4)
local function hex(h) return Color3.fromRGB(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16)) end
local ROSE,JAUNE,CYAN,VIOLET,BLANC=hex"FF2F92",hex"FFE14D",hex"21D4FD",hex"8B5CFF",hex"FFFFFF"
local C={ROSE,JAUNE,CYAN,VIOLET}
local NUIT,SOMBRE,CHEMIN=hex"3A3370",hex"241C50",hex"544A96"
local game=Instance.new("DataModel")
local ws=game:GetService("Workspace")
local function I(cl,par,props) local o=Instance.new(cl);for k,v in props or {} do o[k]=v end;o.Parent=par;return o end
local function modele(n,p) return I("Model",p,{Name=n}) end
local carte=modele("Carte",ws)
carte.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
local function P(par,size,cf,col,o)
	o=o or {}
	local p=Instance.new(o.classe or "Part")
	p.Name=o.nom or "Part";p.Anchored=o.ancre~=false;p.Size=size;p.CFrame=cf;p.Color=col
	p.Material=o.neon and Enum.Material.Neon or o.mat or Enum.Material.SmoothPlastic
	if o.forme then p.Shape=Enum.PartType[o.forme] end
	p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	p.CanCollide=o.solide~=false;p.Transparency=o.trans or 0;p.CastShadow=not o.neon and o.ombre~=false
	if o.fantome then p.CanCollide=false;p.CanQuery=false;p.CanTouch=false end
	p.Parent=par;return p
end
local function cyl(par,d,h,cf,col,o) o=o or {};o.forme="Cylinder";return P(par,V(h,d,d),cf*A(0,0,pi/2),col,o) end
local function boule(par,d,cf,col,o) o=o or {};o.forme="Ball";return P(par,V(d,d,d),cf,col,o) end
local function ampoule(par,d,cf,col) return boule(par,d,cf,col,{neon=true,fantome=true}) end
local function barre(par,a,b,e,col,o) return P(par,V(e,e,(b-a).Magnitude),viser((a+b)/2,b),col,o) end
local function lumiere(p,col,portee,force) I("PointLight",p,{Color=col,Range=portee,Brightness=force}) end
local function invite(p,n,action,objet) return I("ProximityPrompt",p,{Name=n,ActionText=action,ObjectText=objet,MaxActivationDistance=12,RequiresLineOfSight=false,HoldDuration=0}) end
local function ecran(p,lignes)
	local g=I("SurfaceGui",p,{Name="Gui",Face=Enum.NormalId.Front,SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud,PixelsPerStud=30,LightInfluence=0})
	for _,l in lignes do I("TextLabel",g,{Name=l.nom,Text=l.t,Position=UDim2.fromScale(l.x,l.y),Size=UDim2.fromScale(l.w,l.h),BackgroundTransparency=1,TextColor3=l.c or BLANC,TextScaled=true,FontFace=rbx.Font.fromEnum(Enum.Font.FredokaOne)}) end
end
local function guirlande(par,a,b,n,fleche)
	local av=a
	for i=1,n do local t=i/n;local q=a:Lerp(b,t)-V(0,math.sin(t*pi)*fleche,0)
		barre(par,av,q,.12,SOMBRE,{fantome=true,ombre=false});if i<n then ampoule(par,.8,CFrame.new(q),C[i%4+1]) end;av=q end
end
local function auvent(par,o,larg,prof,y,c1)
	local n=math.floor(larg/3)
	for i=1,n do local x=-larg/2+(i-.5)*larg/n
		P(par,V(larg/n,.5,prof+1),o*CFrame.new(x,y,0)*A(-.16,0,0),i%2==0 and BLANC or c1)
		ampoule(par,.8,o*CFrame.new(x,y-1.2,-prof/2-.6),C[i%4+1]) end
end

-- Emplacements des modèles Blender : { modèle, dossier dans Carte, CFrame, couleur, échelle }
local poses={}
local function pose(prop,chemin,cf,col,ech) table.insert(poses,{prop,chemin,{cf:GetComponents()},col and col:ToHex() or "",ech or 1}) end

-- Sol, place, limites
local decor=modele("Decor",carte)
pose("Place","Decor",CFrame.new())
P(decor,V(300,4,300),CFrame.new(0,-2,0),NUIT,{nom="Sol"})
cyl(decor,84,.2,CFrame.new(0,.1,0),CHEMIN)
cyl(decor,46,.24,CFrame.new(0,.14,0),VIOLET,{neon=true});cyl(decor,44.6,.28,CFrame.new(0,.16,0),CHEMIN)
for _,b in {{0,-58,14,40},{-52,-14,42,12},{52,-14,42,12},{0,48,14,34}} do P(decor,V(b[3],.16,b[4]),CFrame.new(b[1],.09,b[2]),CHEMIN) end
for i=0,3 do local cf=A(0,i*pi/2,0)
	P(decor,V(260,60,2),cf*CFrame.new(0,30,-130),NUIT,{trans=1,ombre=false,nom="Limite"})
	for j=-12,12 do local q=cf*CFrame.new(j*10.4,0,-128);P(decor,V(1,6,1),q*CFrame.new(0,3,0),VIOLET);ampoule(decor,1.2,q*CFrame.new(0,6.6,0),C[(j+i)%4+1])
		if j<12 then pose("Cloture","Decor",q,C[(j+i)%4+1]);P(decor,V(10.4,.5,.5),q*CFrame.new(5.2,4.6,0),ROSE,{neon=true}) end end end
local alea=12345;local function R() alea=(alea*16807)%2147483647;return alea/2147483647 end
for i=0,47 do local a=i/48*2*pi;local h=30+R()*55;local cf=A(0,a,0)*CFrame.new(0,h/2-2,-(215+R()*25))
	pose("Immeuble"..(h<48 and "A" or h<66 and "B" or "C"),"Decor",A(0,a,0)*CFrame.new(0,-2,-(215+(i*7)%20)),C[i%4+1])
	P(decor,V(24,h,16),cf,SOMBRE,{ombre=false,fantome=true})
	for k=1,5 do P(decor,V(2.4,2.4,.4),cf*CFrame.new((k%3-1)*6.5,h/2-6-k*4.5,8.2),C[(i+k)%4+1],{neon=true,fantome=true}) end end

-- Place centrale : bancs en cercle, porte-voix
local place=modele("Place",carte)
pose("PorteVoix","Place",CFrame.new())
cyl(place,9,1.4,CFrame.new(0,.7,0),ROSE);cyl(place,7,.3,CFrame.new(0,1.55,0),JAUNE,{neon=true});cyl(place,1.4,9,CFrame.new(0,6,0),BLANC)
for i=0,3 do local cf=CFrame.new(0,10.6,0)*A(0,i*pi/2+pi/4,0)
	for k=0,3 do cyl(place,1.4+k*1.1,.9,cf*A(.2,0,0)*CFrame.new(0,0,-1.2-k*.9)*A(pi/2,0,0),k==3 and JAUNE or ROSE,{neon=k==3}) end end
lumiere(boule(place,2.4,CFrame.new(0,12.4,0),JAUNE,{neon=true}),JAUNE,50,1.6)
local function banc(cf,col)
	pose("Banc","Place",cf,col)
	P(place,V(9,.8,2.6),cf*CFrame.new(0,1.6,0),col);P(place,V(9,2.4,.6),cf*CFrame.new(0,3.4,1.2),col)
	for _,x in {-3.6,3.6} do P(place,V(.8,1.3,2.2),cf*CFrame.new(x,.65,0),BLANC) end
	for _,x in {-3,0,3} do P(place,V(2.4,.3,2.2),cf*CFrame.new(x,2.1,-.1),BLANC,{classe="Seat",nom="Siege",trans=1,ombre=false}) end
end
for i=0,7 do local a=i/8*2*pi+pi/8;local p=V(math.sin(a)*17,0,math.cos(a)*17);banc(viser(p,V(0,0,0)),C[i%4+1]) end
for _,q in {{-31,31},{31,31},{-31,-29},{31,-29}} do local c0=CFrame.new(q[1],0,q[2]);pose("Table","Place",c0,q[1]*q[2]>0 and ROSE or CYAN)
	cyl(place,4.6,1.2,c0*CFrame.new(0,3,0),BLANC);cyl(place,.9,2.6,c0*CFrame.new(0,1.3,0),VIOLET)
	for k=0,3 do local s=c0*A(0,k*pi/2,0)*CFrame.new(0,1,-4.4);cyl(place,2.4,1.8,s*CFrame.new(0,-.1,0),C[k+1]);P(place,V(2,.3,2),s*CFrame.new(0,.95,0)*A(0,pi,0),BLANC,{classe="Seat",nom="Siege",trans=1,ombre=false}) end end
local mats={};for i=0,7 do local a=(i+.5)/8*2*pi;local p=V(math.sin(a)*40,17,math.cos(a)*40);mats[i+1]=p;pose("Lampadaire","Place",A(0,a,0)*CFrame.new(0,0,40),C[i%4+1])
	cyl(place,.9,17,CFrame.new(p-V(0,8.5,0)),VIOLET);local b=ampoule(place,2.2,CFrame.new(p+V(0,.8,0)),C[i%4+1]);lumiere(b,C[i%4+1],34,1.2) end
for i=1,8 do pose("Guirlande","Place",viser(mats[i],mats[i%8+1]));guirlande(place,mats[i],mats[i%8+1],9,4) end

-- Arrivée
local entree=modele("Entree",carte)
pose("Arche","Entree",CFrame.new(0,0,62))
I("SpawnLocation",entree,{Name="Arrivee",Anchored=true,Size=V(16,.4,12),CFrame=CFrame.new(0,.2,36),Color=CYAN,Material=Enum.Material.Neon,Transparency=.4,Duration=0,Neutral=true,TopSurface=Enum.SurfaceType.Smooth})
for _,x in {-15,15} do P(entree,V(4,22,4),CFrame.new(x,11,62),VIOLET);P(entree,V(.6,20,.6),CFrame.new(x,11,59.8),CYAN,{neon=true});ampoule(entree,4,CFrame.new(x,24,62),JAUNE) end
local pan=P(entree,V(36,7,1.6),CFrame.new(0,21,62),SOMBRE);ecran(pan,{{nom="Titre",t="FÊTE FORAINE",x=.04,y=.1,w=.92,h=.8,c=JAUNE}})
P(entree,V(37,.7,2),CFrame.new(0,24.8,62),ROSE,{neon=true});P(entree,V(37,.7,2),CFrame.new(0,17.2,62),ROSE,{neon=true})

-- Attractions
local attr=modele("Attractions",carte)
local function siege(par,cf) local p=P(par,V(2.2,.4,2),cf,BLANC,{classe="Seat",nom="Siege",trans=1,ombre=false,solide=false});p.CanTouch=false;p.CanQuery=false;return p end
do local g=modele("GrandeRoue",attr);g:SetAttribute("Periode",70);g:SetAttribute("AxeY",false)
	local q=34;local ce=CFrame.new(0,q+9,-86);P(g,V(1,1,1),ce,BLANC,{nom="Centre",trans=1,fantome=true})
	local t=modele("Tourne",g);local cs=modele("Cabines",g);local n=12
	for i=0,23 do pose("AmpoulesRoue","Attractions/GrandeRoue/Tourne",ce*A(0,0,i/12*pi),C[i%4+1]) end
	pose("RoueTourne","Attractions/GrandeRoue/Tourne",ce);pose("RoueSupport","Attractions/GrandeRoue",CFrame.new(0,0,-86))
	for _,d in {-5,5} do for k,r in {q,q*.7} do for i=0,23 do local a,b=i/24*2*pi,(i+1)/24*2*pi
		barre(t,(ce*CFrame.new(math.cos(a)*r,math.sin(a)*r,d)).Position,(ce*CFrame.new(math.cos(b)*r,math.sin(b)*r,d)).Position,k==1 and 1 or .7,k==1 and ROSE or VIOLET,{neon=true,fantome=true}) end end
		for i=0,n-1 do local a=i/n*2*pi;local bout=(ce*CFrame.new(math.cos(a)*q,math.sin(a)*q,d)).Position
			barre(t,(ce*CFrame.new(0,0,d)).Position,bout,.5,BLANC,{fantome=true});ampoule(t,2.2,CFrame.new(bout)+V(0,0,d>0 and .8 or -.8),C[i%4+1]).Name="Ampoule" end
		for _,s in {-1,1} do barre(g,V(0,q+9,-86+d*1.5),V(s*20,0,-86+d*2.2),2,CYAN) end end
	P(t,V(14,5,5),ce*A(0,pi/2,0),JAUNE,{forme="Cylinder",fantome=true})
	for i=0,n-1 do local a=(i+.5)/n*2*pi;local c0=ce*CFrame.new(math.cos(a)*q,math.sin(a)*q,0);local m=modele("Cabine"..(i+1),cs);pose("Cabine","Attractions/GrandeRoue/Cabines/Cabine"..(i+1),c0,C[i%4+1])
		local col=C[i%4+1];P(m,V(.5,.5,10.4),c0,BLANC,{nom="Pivot",fantome=true})
		local o={fantome=true};local b=c0*CFrame.new(0,-6.2,0)
		P(m,V(8,.6,7),b,col,o);for _,x in {-3.8,3.8} do P(m,V(.5,2.6,7),b*CFrame.new(x,1.4,0),col,o) end
		for _,z in {-3.3,3.3} do P(m,V(8,1.4,.4),b*CFrame.new(0,.9,z),BLANC,o) end
		for _,x in {-3.6,3.6} do P(m,V(.3,5.6,.3),b*CFrame.new(x,3.2,0),BLANC,o) end
		P(m,V(9,.6,8),b*CFrame.new(0,6.1,0),C[(i+1)%4+1],o)
		for _,z in {-1.5,1.5} do siege(m,b*CFrame.new(-2.5,1.1,z)*A(0,-pi/2,0));siege(m,b*CFrame.new(2.5,1.1,z)*A(0,pi/2,0)) end end
	local quai=P(g,V(26,1,12),CFrame.new(0,.5,-64),VIOLET,{nom="Quai"});invite(quai,"Monter","Monter","Grande roue (gratuit)")
	P(g,V(26,.4,.4),CFrame.new(0,1.1,-58),CYAN,{neon=true,fantome=true})
	lumiere(ampoule(g,1,CFrame.new(0,14,-70),ROSE),ROSE,48,1.6)
end
do local g=modele("Carrousel",attr);g:SetAttribute("Periode",24);g:SetAttribute("AxeY",true)
	local ce=CFrame.new(-84,0,-22);P(g,V(1,1,1),ce*CFrame.new(0,2,0),BLANC,{nom="Centre",trans=1,fantome=true})
	cyl(g,42,1.6,ce*CFrame.new(0,.8,0),ROSE);local t=modele("Tourne",g);local cs=modele("Cabines",g);local fa={fantome=true}
	pose("CarrouselBase","Attractions/Carrousel",ce);pose("CarrouselTourne","Attractions/Carrousel/Tourne",ce)
	cyl(t,40,.4,ce*CFrame.new(0,1.8,0),BLANC,{fantome=true});cyl(t,8,16,ce*CFrame.new(0,9.6,0),VIOLET,{fantome=true})
	for i=0,15 do local a=ce*A(0,i/16*2*pi,0);for k=0,5 do local r1,r2=21-k*3.5,17.5-k*3.5
		local l=2*r1*math.tan(pi/16)+.2;P(t,V(l,.5,4.3),a*CFrame.new(0,18+k*1.9+.95,-(r1+r2)/2)*A(-.5,0,0),(i%2==0) and ROSE or BLANC,{fantome=true}) end
		P(t,V(8.5,2,.5),a*CFrame.new(0,17.2,-20.8),i%2==0 and CYAN or JAUNE,{fantome=true});ampoule(t,1,a*CFrame.new(0,16,-21),JAUNE) end
	ampoule(t,3,ce*CFrame.new(0,30.5,0),JAUNE)
	local m=modele("Chevaux",cs);P(m,V(1,1,1),ce*CFrame.new(0,2,0),BLANC,{nom="Pivot",trans=1,fantome=true})
	for i=0,11 do local r=i%2==0 and 16.5 or 11;local c0=ce*A(0,i/12*2*pi,0)*CFrame.new(0,5+(i%3)*.6,-r)*A(0,pi/2,0);local col=i%3==0 and BLANC or C[i%4+1];pose("Cheval","Attractions/Carrousel/Cabines/Chevaux",c0,col)
		P(m,V(1.8,2,4.6),c0,col,fa);P(m,V(1.1,2.8,1.2),c0*CFrame.new(0,1.8,-2.2)*A(-.35,0,0),col,fa);P(m,V(1,1.1,2.2),c0*CFrame.new(0,3,-3.2),col,fa)
		P(m,V(.4,2.6,1),c0*CFrame.new(0,2.1,-1.5)*A(-.35,0,0),JAUNE,fa);P(m,V(2,.4,2),c0*CFrame.new(0,1.1,.4),VIOLET,fa)
		for _,x in {-.6,.6} do for _,z in {-1.7,1.7} do P(m,V(.6,2.2,.6),c0*CFrame.new(x,-1.8,z),col,fa) end end
		cyl(m,.4,14,c0*CFrame.new(0,4.5,-.9),JAUNE,{fantome=true});siege(m,c0*CFrame.new(0,1.4,.4)) end
	local quai=P(g,V(10,1,16),ce*CFrame.new(25,.5,0),VIOLET,{nom="Quai"});invite(quai,"Monter","Monter","Carrousel (gratuit)")
	lumiere(ampoule(g,.6,ce*CFrame.new(12,14.5,6),JAUNE),ROSE,46,1.8)
end

-- Stand de tir (4 lignes côte à côte pour discuter)
do local s=modele("StandTir",carte);local o=viser(V(74,0,-20),V(0,0,-20))
	pose("StandTir","StandTir",o)
	local larg=44;P(s,V(larg,1,20),o*CFrame.new(0,.3,8),SOMBRE);P(s,V(larg,18,1),o*CFrame.new(0,9,18),VIOLET)
	for _,x in {-larg/2,larg/2} do P(s,V(1,18,19),o*CFrame.new(x,9,8.5),ROSE);cyl(s,1,17,o*CFrame.new(x,8.5,-5),BLANC) end
	P(s,V(larg,3.4,2.4),o*CFrame.new(0,1.7,0),CYAN);P(s,V(larg+1,.5,3.2),o*CFrame.new(0,3.6,0),BLANC);P(s,V(larg,.4,.4),o*CFrame.new(0,3.2,-1.5),JAUNE,{neon=true,fantome=true})
	auvent(s,o*CFrame.new(0,0,5),larg+2,24,18.5,ROSE)
	local e=P(s,V(30,6,1),o*CFrame.new(0,24,-6),SOMBRE);ecran(e,{{nom="Titre",t="STAND DE TIR",x=.04,y=.1,w=.92,h=.8,c=CYAN}})
	P(s,V(31,.6,1.4),o*CFrame.new(0,27.3,-6),JAUNE,{neon=true});P(s,V(31,.6,1.4),o*CFrame.new(0,20.7,-6),JAUNE,{neon=true})
	local ls=modele("Lignes",s)
	for i=1,4 do local c0=o*CFrame.new((i-2.5)*11,0,0);local l=modele("Ligne"..i,ls)
		local sol=P(l,V(8,.3,6),c0*CFrame.new(0,.25,-5),C[i],{nom="Sol",neon=true,trans=.35,ombre=false});invite(sol,"Jouer","Jouer (20 pièces)","Stand de tir")
		P(l,V(1,1,1),viser((c0*CFrame.new(0,8.4,-1)).Position,(c0*CFrame.new(0,8.4,16)).Position),BLANC,{nom="Vue",trans=1,fantome=true})
		if i<4 then P(l,V(.5,7,14),c0*CFrame.new(5.5*-1*-1,4,10),SOMBRE) end
		for _,y in {5.6,9.8} do P(l,V(9.6,.5,1),c0*CFrame.new(0,y-1.9,16),BLANC) end
		local cb=modele("Cibles",l)
		for r=0,1 do for k=-1,1 do local m=modele("Cible"..(r*3+k+2),cb);local q=c0*CFrame.new(k*3.2,5.6+r*4.2,15.6);pose("Cible","StandTir/Lignes/Ligne"..i.."/Cibles/Cible"..(r*3+k+2),q)
			P(m,V(.6,2.9,2.9),q*A(0,pi/2,0),hex"463C6E",{nom="Disque",forme="Cylinder",solide=false});P(m,V(.7,1.1,1.1),q*A(0,pi/2,0)*CFrame.new(.1,0,0),BLANC,{nom="Coeur",forme="Cylinder",solide=false})
			I("ClickDetector",m,{MaxActivationDistance=48}) end end
		pose("Pistolet","StandTir/Lignes/Ligne"..i,c0*CFrame.new(2.8,4.4,0)*A(0,pi,0),C[i])
		P(l,V(1.4,.8,4.4),c0*CFrame.new(2.8,4.4,0),C[i],{nom="Pistolet",neon=true,fantome=true})
	end
	-- peluches au plafond
	for i=0,8 do local q=o*CFrame.new(-18+i*4.5,14.6,16.2);local c=C[i%4+1];pose("Peluche","StandTir",q,c);boule(s,2.2,q,c,{fantome=true});boule(s,1.6,q*CFrame.new(0,1.5,0),c,{fantome=true});for _,x in {-.6,.6} do boule(s,.7,q*CFrame.new(x,2.3,0),c,{fantome=true}) end end
	for _,x in {-12,12} do lumiere(ampoule(s,.8,o*CFrame.new(x,14,5),BLANC),BLANC,30,1.3) end
end

-- Accessoires à gagner (servent aussi de vitrine)
local HAUT,DOS="HatAttachment","BodyBackAttachment"
local acc={
	Oreilles={att=HAUT,off=V(0,-.1,0),{V(1.5,.15,.3),CFrame.new(),SOMBRE},{V(.5,.6,.15),CFrame.new(-.5,.35,0)*A(0,0,.35),ROSE,true},{V(.5,.6,.15),CFrame.new(.5,.35,0)*A(0,0,-.35),ROSE,true}},
	Couronne={att=HAUT,off=V(0,-.1,0)},Halo={att=HAUT,off=V(0,-.9,0)},Ailes={att=DOS,off=V(0,0,-.3),{V(.4,1,.2),CFrame.new(),SOMBRE}}}
for i=0,7 do local a=A(0,i/8*2*pi,0);table.insert(acc.Couronne,{V(.52,.35,.12),a*CFrame.new(0,0,-.6),JAUNE});if i%2==0 then table.insert(acc.Couronne,{V(.22,.5,.12),a*CFrame.new(0,.35,-.6),C[i/2%4+1],true}) end end
for i=0,11 do table.insert(acc.Halo,{V(.42,.16,.16),A(0,i/12*2*pi,0)*CFrame.new(0,0,-.75),CYAN,true}) end
for _,s in {-1,1} do for k=0,3 do table.insert(acc.Ailes,{V(.3,2.2-k*.35,.12),CFrame.new(s*(.55+k*.5),.7-k*.32,.12)*A(0,0,-s*(.5+k*.32)),k%2==0 and CYAN or VIOLET,true}) end end
local ss=game:GetService("ServerStorage");local dossier=I("Folder",ss,{Name="Accessoires"})
for nom,def in acc do local a=I("Accessory",dossier,{Name=nom});local h=P(a,V(.2,.2,.2),CFrame.new(),BLANC,{nom="Handle",trans=1,ancre=false,fantome=true});h.Massless=true
	I("Attachment",h,{Name=def.att,CFrame=CFrame.new(def.off)})
	for _,d in def do if type(d)=="table" then local p=P(a,d[1],d[2],d[3],{neon=d[4],ancre=false,fantome=true});p.Massless=true;I("Weld",p,{Part0=h,Part1=p,C0=d[2]}) end end end

-- Comptoir des lots
do local s=modele("Lots",carte);local o=viser(V(64,0,34),V(0,0,8));pose("StandLots","Lots",o);local c=P(s,V(24,3.4,3),o*CFrame.new(0,1.7,0),ROSE,{nom="Comptoir"});invite(c,"Ouvrir","Voir les lots","Comptoir des lots")
	P(s,V(25,.5,4),o*CFrame.new(0,3.6,0),BLANC);P(s,V(24,16,1),o*CFrame.new(0,8,11),VIOLET);for _,x in {-12,12} do P(s,V(1,16,12),o*CFrame.new(x,8,5.5),CYAN);cyl(s,.9,15,o*CFrame.new(x,7.5,-3),BLANC) end
	auvent(s,o*CFrame.new(0,0,4),26,16,16.5,CYAN)
	local e=P(s,V(20,5,1),o*CFrame.new(0,21,-4),SOMBRE);ecran(e,{{nom="Titre",t="LOTS À GAGNER",x=.04,y=.1,w=.92,h=.8,c=JAUNE}});P(s,V(21,.6,1.4),o*CFrame.new(0,23.8,-4),ROSE,{neon=true})
	local k=0;for _,nom in {"Oreilles","Couronne","Halo","Ailes"} do local q=o*CFrame.new(-8+k*5.3,0,3.4);k+=1;pose(nom,"Lots",q*CFrame.new(0,nom=="Ailes" and 7.4 or 6.4,0),nil,1.9);cyl(s,3.4,5,q*CFrame.new(0,2.5,0),BLANC)
		for _,d in acc[nom] do if type(d)=="table" then P(s,d[1]*1.9,q*CFrame.new(0,nom=="Ailes" and 7.4 or 6.4,0)*CFrame.new(d[2].Position*1.9)*(d[2]-d[2].Position),d[3],{neon=d[4],fantome=true}) end end end
	lumiere(ampoule(s,.8,o*CFrame.new(0,13,3),BLANC),BLANC,30,1.5)
end

-- Écran des débats
do local s=modele("Debat",carte);local o=viser(V(-66,0,36),V(0,0,6));pose("EcranDebat","Debat",o)
	local e=P(s,V(40,17,1.4),o*CFrame.new(0,16,0),SOMBRE,{nom="Ecran"})
	ecran(e,{{nom="Entete",t="LE DÉBAT",x=.3,y=.04,w=.4,h=.16,c=JAUNE},{nom="Question",t="Pain au chocolat ou chocolatine ?",x=.05,y=.24,w=.9,h=.38},{nom="ChoixA",t="Pain au chocolat : 0",x=.03,y=.7,w=.45,h=.2,c=hex"FF7DBB"},{nom="ChoixB",t="Chocolatine : 0",x=.52,y=.7,w=.45,h=.2,c=CYAN}})
	for _,y in {7.2,24.8} do P(s,V(41,.7,1.8),o*CFrame.new(0,y,0),ROSE,{neon=true}) end;for _,x in {-17,17} do P(s,V(2,8,2),o*CFrame.new(x,4,.4),VIOLET) end
	-- Vu de face, la gauche de l'écran est côté +X local.
	for _,d in {{"DalleA",10,ROSE},{"DalleB",-10,CYAN}} do P(s,V(17,.3,14),o*CFrame.new(d[2],.2,-11),d[3],{nom=d[1],neon=true,trans=.45,ombre=false}) end
	lumiere(ampoule(s,.8,o*CFrame.new(0,26.5,-3),ROSE),BLANC,36,1.2)
end

-- Buvettes décoratives entre les pôles
for i,b in {{-38,-62,ROSE,"BARBE À PAPA"},{40,-64,JAUNE,"POP-CORN"},{-34,74,CYAN,"CRÊPES"},{36,74,VIOLET,"GAUFRES"}} do
	local s=modele("Buvette"..i,decor);local o=viser(V(b[1],0,b[2]),V(0,0,b[2]>0 and 50 or 0));pose("Buvette","Decor/Buvette"..i,o,b[3]);pose("Enseigne"..i,"Decor/Buvette"..i,o*CFrame.new(0,14.6,-3));P(s,V(14,3.6,2.4),o*CFrame.new(0,1.8,0),b[3]);P(s,V(15,.5,3.2),o*CFrame.new(0,3.8,0),BLANC);P(s,V(14,11,.8),o*CFrame.new(0,5.5,8),VIOLET)
	for _,x in {-7,7} do P(s,V(.8,11,8),o*CFrame.new(x,5.5,4),b[3]) end;auvent(s,o*CFrame.new(0,0,3),15,12,11.6,b[3])
	local e=P(s,V(13,3,.8),o*CFrame.new(0,14.6,-3),SOMBRE);ecran(e,{{nom="Titre",t=b[4],x=.04,y=.1,w=.92,h=.8,c=BLANC}})
	for k=-2,2 do local q=o*CFrame.new(k*2.4,4,0);pose(({"Barbapapa","Popcorn","Crepe","Gaufre"})[i],"Decor/Buvette"..i,q,C[(k+i)%4+1]);cyl(s,.9,1.2,q*CFrame.new(0,.6,0),k%2==0 and ROSE or BLANC,{fantome=true});boule(s,1.5,q*CFrame.new(0,1.8,0),C[(k+i)%4+1],{fantome=true}) end
	lumiere(ampoule(s,.7,o*CFrame.new(0,8.5,2),BLANC),b[3],24,1.6)
end

-- Ambiance
local L=game:GetService("Lighting");L.ClockTime=0;L.Brightness=1.2;L.Ambient=hex"6A5FA8";L.OutdoorAmbient=hex"7468B8";L.GlobalShadows=true;L.ExposureCompensation=.25;L.FogEnd=100000
L.Technology=Enum.Technology.ShadowMap
I("BloomEffect",L,{Intensity=.7,Size=28,Threshold=1.6});I("ColorCorrectionEffect",L,{Saturation=.12,Contrast=.06});I("Sky",L,{StarCount=5000,CelestialBodiesShown=true})
I("Atmosphere",L,{Density=.22,Color=hex"7A4FC0",Decay=hex"2B1760",Glare=0,Haze=1.2,Offset=0})
ws.StreamingEnabled=false
game:GetService("StarterPlayer").CharacterUseJumpPower=true

-- Poses pour Blender (json) et pour l'installateur (dans le jeu)
for nom in acc do pose(nom,"",CFrame.new()) end
local origines={};local liste={}
for _,p in poses do if not origines[p[1]] then origines[p[1]]={(#liste%6)*110,0,(#liste//6)*110};table.insert(liste,p[1]) end end
fs.writeFile("../blender/poses.json",serde.encode("json",{poses=poses,origines=origines,ordre=liste}))
local src={"-- Généré par construire.luau\nreturn {\norigines = {"}
for _,n in liste do table.insert(src,`{n}=\{{table.concat(origines[n],",")}},`) end
table.insert(src,"},\nposes = {")
for _,p in poses do local n={};for i,x in p[3] do n[i]=string.format("%.5g",x) end;if p[2]~="" then table.insert(src,`\{"{p[1]}","{p[2]}",\{{table.concat(n,",")}},"{p[4]}",{p[5]}},`) end end
table.insert(src,"},\n}")
local inst=I("ModuleScript",ss,{Name="InstallerModeles",Source=fs.readFile("src/InstallerModeles.luau")})
I("ModuleScript",inst,{Name="Poses",Source=table.concat(src,"\n")})

-- Scripts : chaque fichier de src/commun, src/serveur et src/client devient un module.
local rs=game:GetService("ReplicatedStorage")
local function modules(dossier,parent) local l=fs.readDir("src/"..dossier);table.sort(l);for _,f in l do I("ModuleScript",parent,{Name=f:match("^(%w+)%.luau$"),Source=fs.readFile(`src/{dossier}/{f}`)}) end end
modules("commun",I("Folder",rs,{Name="Commun"}))
local re=I("Folder",rs,{Name="Reseau"});for _,n in {"Notif","Action","Evenement"} do I("RemoteEvent",re,{Name=n}) end;I("RemoteFunction",re,{Name="Echange"})
modules("serveur",I("Script",game:GetService("ServerScriptService"),{Name="Serveur",Source=fs.readFile("src/Serveur.server.luau")}))
local sp=I("StarterPlayerScripts",game:GetService("StarterPlayer"),{Name="StarterPlayerScripts"})
modules("client",I("LocalScript",sp,{Name="Client",Source=fs.readFile("src/Client.client.luau")}))
fs.writeFile("FeteForaine.rbxl",rbx.serializePlace(game))

-- Les orientations doivent survivre à l'enregistrement.
-- Contrôle : relire le fichier et vérifier ce que les scripts attendent.
local relu=rbx.deserializePlace(fs.readFile("FeteForaine.rbxl"));local c=relu:GetService("Workspace").Carte
assert(#c.StandTir.Lignes:GetChildren()==4 and #c.StandTir.Lignes.Ligne1.Cibles:GetChildren()==6)
for _,l in c.StandTir.Lignes:GetChildren() do assert(l.Sol:FindFirstChildOfClass("ProximityPrompt") and l.Vue) end
for _,a in c.Attractions:GetChildren() do assert(a.Centre and a.Tourne and a.Quai:FindFirstChildOfClass("ProximityPrompt") and a:GetAttribute("Periode"));for _,k in a.Cabines:GetChildren() do assert(k.Pivot) end end
assert(c.Debat.Ecran.Gui.Question and c.Debat.Ecran.Gui.ChoixA and c.Debat.DalleA and c.Debat.DalleB and c.Lots.Comptoir.Ouvrir)
local av,ap=ws.Carte.Attractions.GrandeRoue.Tourne:GetChildren(),c.Attractions.GrandeRoue.Tourne:GetChildren()
for i,p in av do local x,y={p.CFrame:GetComponents()},{ap[i].CFrame:GetComponents()};for k=1,12 do assert(math.abs(x[k]-y[k])<1e-3) end end
local Config=require("./src/commun/Config")
for _,l in Config.LOTS do if l.genre=="accessoire" then assert(relu:GetService("ServerStorage").Accessoires[l.cle]) end end
assert(Config.gainMinute(false,false,false)*2==Config.PRIX_TIR,"2 minutes par partie")
assert(Config.gainMinute(true,true,true)==40 and Config.tickets(99)==25 and Config.tickets(-1)==0)
for _,l in Config.LOTS do if l.genre=="pieces" then assert(Config.TICKETS_MAX/l.prix*l.pieces<Config.PRIX_TIR,"pas d'argent infini") end end

local sortie={};local sieges=0
for _,p in ws:GetDescendants() do if p:IsA("BasePart") then if p:IsA("Seat") then sieges+=1 end
	if p.Transparency<1 then local t;local g=p:FindFirstChild("Gui");if g then t={};for _,l in g:GetChildren() do table.insert(t,{l.Text,l.Position.X.Scale,l.Position.Y.Scale,l.Size.X.Scale,l.Size.Y.Scale,l.TextColor3:ToHex()}) end end
	local lum=p:FindFirstChildOfClass("PointLight")
	table.insert(sortie,{s={p.Size.X,p.Size.Y,p.Size.Z},c={p.CFrame:GetComponents()},k=p.Color:ToHex(),n=p.Material==Enum.Material.Neon,a=p.Transparency,f=p:IsA("Part") and p.Shape.Name or "Block",t=t,l=lum and {lum.Color:ToHex(),lum.Range,lum.Brightness} or nil}) end end end
fs.writeFile("apercu.json",serde.encode("json",sortie))
print("pièces visibles",#sortie,"sièges",sieges,"OK")
