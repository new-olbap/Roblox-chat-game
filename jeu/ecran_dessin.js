// Moteur d'interface Roblox : mise en page, dessin, recherche de défauts. ecran.mjs le charge dans une page Chromium.
// Règles : doc officielle, et mesures faites dans Studio par github.com/Anime-Vanguards/r-interface (dossier docs/).
// Pour chaque objet : x, y, l, h = son rectangle dans le repère du parent, avant les UIScale ; s = produit des UIScale ;
// cx, cy, angle = son centre et sa rotation à l'écran.
'use strict'

const mots = (t) => new Set(t.split(' '))
const VUES = {} // numéro → image d'un ViewportFrame, remplies par ecran.mjs
const IMAGES = {} // « opaque://n » → image faite par le jeu, remplies par ecran.mjs ; et ses copies teintées
const VISIBLES = mots('Frame TextLabel TextButton TextBox ImageLabel ImageButton ScrollingFrame CanvasGroup ViewportFrame VideoFrame')
const TEXTES = mots('TextLabel TextButton TextBox')
const TOUCHES = mots('TextButton ImageButton TextBox')
const BARRE = 58 // hauteur de la barre du haut de Roblox
const ROBLOX = 195 // jusqu'où vont ses boutons ; à droite, la place est libre
const DEFAUT = {
	Size: [0, 0, 0, 0], Position: [0, 0, 0, 0], AnchorPoint: [0, 0], ZIndex: 1, LayoutOrder: 0, Rotation: 0, AutomaticSize: 'None',
	BackgroundColor3: 'A3A2A5', BackgroundTransparency: 0, BorderSizePixel: 1, BorderColor3: '1B2A35', DisplayOrder: 0,
	Text: '', TextColor3: '1B2A35', TextTransparency: 0, TextSize: 8, TextXAlignment: 'Center', TextYAlignment: 'Center', LineHeight: 1,
	TextTruncate: 'None', MaxVisibleGraphemes: -1, TextStrokeColor3: '000000', TextStrokeTransparency: 1,
	FontFace: { famille: 'LegacyArial', graisse: 400, style: 'Normal' },
	CanvasSize: [0, 0, 2, 0], CanvasPosition: [0, 0], AutomaticCanvasSize: 'None', ScrollBarThickness: 12, ScrollBarImageColor3: 'FFFFFF',
	ScrollBarImageTransparency: 0, ImageTransparency: 0, GroupTransparency: 0,
}
const v = (n, cle) => n.p[cle] ?? DEFAUT[cle]
const deco = (n, classe) => n.deco[classe]?.[0]
const borne = (x, min, max) => Math.min(Math.max(x, min), max)
const arrondi = (x) => Math.floor(x + 0.501) // Roblox arrondit la demie vers le haut, à un cheveu près

// Mieux vaut dire ce qu'on ne sait pas dessiner que montrer une fausse image. ecran.mjs affiche cette liste.
const avertis = new Set()
const ABSENTS = mots('UIPageLayout UITableLayout UIFlexItem Path2D ParticleEmitter2D Folder')
const SEULEMENT = {
	UIListLayout: { Wraps: false, HorizontalFlex: 'None', VerticalFlex: 'None' },
	UIGradient: { Type: 'Linear', TileMode: 'Clamp', Scale: 1 },
	ScrollingFrame: { VerticalScrollBarInset: 'None', HorizontalScrollBarInset: 'None' },
	CanvasGroup: { GroupColor3: 'FFFFFF' },
	ImageLabel: { ScaleType: ['Stretch', 'Slice'] },
	ImageButton: { ScaleType: ['Stretch', 'Slice'] },
	ScreenGui: { ScreenInsets: ['CoreUISafeInsets', 'DeviceSafeInsets', 'None'] },
}

// 1. L'arbre : les objets visibles d'un côté, leurs décorations (UICorner, UIStroke…) de l'autre
let tous = [] // tous les nœuds, dans l'ordre de l'arbre : ecran.luau garde la même liste
function preparer(a, parent) {
	const n = { c: a.c, nom: a.n, p: a.p ?? {}, monde: a.monde, parent, enfants: [], deco: {}, s: 1, angle: 0 }
	tous.push(n)
	if (ABSENTS.has(a.c)) avertis.add(`${a.c} n'est pas dessiné`)
	for (const [cle, permis] of Object.entries(SEULEMENT[a.c] ?? {})) {
		if (n.p[cle] !== undefined && ![].concat(permis).includes(n.p[cle])) avertis.add(`${a.c}.${cle} = ${n.p[cle]} n'est pas dessiné`)
	}
	for (const e of a.e ?? []) {
		const f = preparer(e, n)
		if (VISIBLES.has(e.c)) n.enfants.push(f)
		else (n.deco[e.c] ??= []).push(f)
	}
	n.propre = deco(n, 'UIScale')?.p.Scale ?? 1
	return n
}

// 2. Mise en page
const deUDim = (u, base) => u[0] * base + u[1]
const aligner = (mode, reste) => (mode === 'Center' ? reste / 2 : mode === 'Right' || mode === 'Bottom' ? reste : 0)
const taille = (n) => [n.l * n.propre, n.h * n.propre]

// UIPadding : [gauche, haut, droite, bas]. Quand on mesure un objet automatique, la part relative ne compte pas.
function marges(n, l, h, mesure) {
	const p = deco(n, 'UIPadding')?.p ?? {}
	const m = (cote, base) => deUDim(p['Padding' + cote] ?? [0, 0], mesure ? 0 : base)
	return [m('Left', l), m('Top', h), m('Right', l), m('Bottom', h)]
}
function borner(n, l, h) {
	const p = deco(n, 'UISizeConstraint')?.p
	const [a, b] = [p?.MinSize ?? [0, 0], p?.MaxSize ?? [1e9, 1e9]]
	return p && a[0] <= b[0] && a[1] <= b[1] ? [borne(l, a[0], b[0]), borne(h, a[1], b[1])] : [l, h]
}
function proportionner(n, l, h, L, H) {
	const p = deco(n, 'UIAspectRatioConstraint')?.p
	if (!p) return [l, h]
	const r = p.AspectRatio ?? 1
	if ((p.AspectType ?? 'FitWithinMaxSize') === 'FitWithinMaxSize') return l > h * r ? [h * r, h] : [l, l / r]
	const large = (p.DominantAxis ?? 'Width') === 'Width' ? Math.min(l, H * r) : Math.min(h * r, L)
	return [large, large / r]
}

// Donne sa taille à n dans la boîte L x H de son parent, puis place ses enfants. place : largeur qu'un objet automatique peut prendre.
function tailler(n, L, H, place) {
	const t = v(n, 'Size'), c = n.p.SizeConstraint
	n.refL = L
	n.refH = H
	let [l, h] = borner(n, deUDim(t, c === 'RelativeYY' ? H : L), t[2] * (c === 'RelativeXX' ? L : H) + t[3])
	if (v(n, 'AutomaticSize') !== 'None' && n.c !== 'ScrollingFrame') [l, h] = grandir(n, l, h, place / n.propre)
	else n.place = undefined
	// shortcut: la taille automatique ignore les proportions, à améliorer si un objet porte AutomaticSize et UIAspectRatioConstraint
	fixer(n, ...proportionner(n, l, h, L, H), v(n, 'AutomaticSize') !== 'None' && n.c !== 'ScrollingFrame')
}
function fixer(n, l, h, dejaPlace) {
	n.l = l
	n.h = h
	if (dejaPlace) return
	n.bl = l
	n.bh = h
	if (n.c === 'ScrollingFrame') derouler(n)
	else disposer(n, false)
}

// AutomaticSize en deux passes, comme Roblox : une taille « stable » (bl x bh) d'après les mesures en pixels,
// puis les enfants placés dedans, qui peuvent encore pousser le bord.
// shortcut: seuls les enfants directs poussent, à améliorer si un petit-enfant dépasse de son cadre
function grandir(n, l, h, place) {
	const auto = v(n, 'AutomaticSize'), enX = auto !== 'Y', enY = auto !== 'X'
	const [max, maxH] = borner(n, 1e9, 1e9)
	const etirer = (e, m) => [enX ? Math.max(n.bl, e[0] + m[0] + m[2]) : l, enY ? Math.max(n.bh, e[1] + m[1] + m[3]) : h]
	const m = marges(n, l, h, true)
	n.place = (enX ? Math.min(place, max) : l) - m[0] - m[2]
	n.bl = l
	n.bh = h
	const e = disposer(n, true)
	const t = TEXTES.has(n.c) ? mesurerTexte(n, n.place) : [0, 0]
	const [sl, sh] = etirer(borner(n, Math.max(e[0], t[0]), Math.max(e[1], t[1])), m)
	n.bl = Math.min(sl, max)
	n.bh = Math.min(sh, maxH)
	return etirer(disposer(n, false), marges(n, n.bl, n.bh))
}

// Place les enfants de n dans sa boîte bl x bh et rend l'étendue [l, h] qu'ils occupent.
function disposer(n, mesure) {
	const auto = v(n, n.c === 'ScrollingFrame' ? 'AutomaticCanvasSize' : 'AutomaticSize')
	const [enX, enY] = [mesure && auto !== 'Y' && auto !== 'None', mesure && auto !== 'X' && auto !== 'None']
	const m = marges(n, n.bl, n.bh, mesure)
	const L = enX ? n.bl : n.bl - m[0] - m[2], H = enY ? n.bh : n.bh - m[1] - m[3]
	const place = n.place ?? L
	const liste = deco(n, 'UIListLayout')?.p, grille = deco(n, 'UIGridLayout')?.p
	for (const e of n.enfants) e.s = n.s * e.propre
	let etendue = [0, 0]
	if (grille || liste) {
		const ordre = (grille ?? liste).SortOrder === 'LayoutOrder' ? (a, b) => v(a, 'LayoutOrder') - v(b, 'LayoutOrder') : (a, b) => (a.nom < b.nom ? -1 : a.nom > b.nom ? 1 : 0)
		const rang = n.enfants.slice().sort(ordre)
		if (rang.length) etendue = grille ? enGrille(grille, rang, L, H) : enListe(liste, rang, L, H, place)
		;(deco(n, 'UIGridLayout') ?? deco(n, 'UIListLayout')).etendue = etendue
	} else {
		for (const e of n.enfants) {
			const p = v(e, 'Position'), a = v(e, 'AnchorPoint').map((x) => borne(x, 0, 1))
			const px = p[0] * (enX ? 0 : L) + p[1], py = p[2] * (enY ? 0 : H) + p[3]
			tailler(e, L, H, (1 - a[0]) * (place - px) + a[0] * px)
			const [l, h] = taille(e)
			e.x = px - a[0] * l
			e.y = py - a[1] * h
			etendue = [Math.max(etendue[0], e.x + l), Math.max(etendue[1], e.y + h)]
		}
	}
	for (const e of n.enfants) {
		e.x += m[0]
		e.y += m[1]
	}
	return etendue
}
function enListe(p, rang, L, H, place) {
	const i = p.FillDirection === 'Horizontal' ? 0 : 1, boite = [L, H] // i : l'axe de la liste
	const alignements = [p.HorizontalAlignment, p.VerticalAlignment]
	const ecart = deUDim(p.Padding ?? [0, 0], boite[i])
	for (const e of rang) tailler(e, L, H, place)
	const total = rang.reduce((t, e) => t + taille(e)[i] + ecart, -ecart)
	let fil = aligner(alignements[i], boite[i] - total)
	const etendue = []
	etendue[i] = total
	etendue[1 - i] = Math.max(...rang.map((e) => taille(e)[1 - i]))
	for (const e of rang) {
		const travers = aligner(alignements[1 - i], boite[1 - i] - taille(e)[1 - i])
		;[e.x, e.y] = i ? [travers, fil] : [fil, travers]
		fil += taille(e)[i] + ecart
	}
	return etendue
}
function enGrille(p, rang, L, H) {
	const i = p.FillDirection === 'Vertical' ? 1 : 0, boite = [L, H] // i : l'axe qu'on remplit d'abord
	const c = p.CellSize ?? [0, 100, 0, 100], d = p.CellPadding ?? [0, 5, 0, 5]
	const cote = [deUDim(c, L), c[2] * H + c[3]], pas = [cote[0] + deUDim(d, L), cote[1] + d[2] * H + d[3]]
	const tient = Math.max(1, Math.floor((boite[i] + pas[i] - cote[i]) / pas[i] + 1e-5))
	const par = Math.min(tient, p.FillDirectionMaxCells > 0 ? p.FillDirectionMaxCells : tient, rang.length)
	const nb = []
	nb[i] = par
	nb[1 - i] = Math.ceil(rang.length / par)
	const total = [0, 1].map((a) => nb[a] * pas[a] - (pas[a] - cote[a]))
	const debut = [aligner(p.HorizontalAlignment, L - total[0]), aligner(p.VerticalAlignment, H - total[1])]
	const coin = p.StartCorner ?? 'TopLeft'
	rang.forEach((e, k) => {
		const q = []
		q[i] = k % par
		q[1 - i] = Math.floor(k / par)
		if (coin.endsWith('Right')) q[0] = nb[0] - 1 - q[0]
		if (coin.startsWith('Bottom')) q[1] = nb[1] - 1 - q[1]
		e.place = undefined
		fixer(e, ...proportionner(e, ...borner(e, ...cote), ...cote))
		const t = taille(e)
		;[e.x, e.y] = [0, 1].map((a) => debut[a] + q[a] * pas[a] + (cote[a] - t[a]) / 2)
	})
	return total
}
function derouler(n) {
	const t = v(n, 'CanvasSize'), auto = v(n, 'AutomaticCanvasSize')
	const toile = [deUDim(t, n.refL ?? n.l), t[2] * (n.refH ?? n.h) + t[3]]
	if (auto !== 'None') {
		const e = disposer(n, true), m = marges(n, 0, 0, true)
		if (auto !== 'Y') toile[0] = Math.max(toile[0], e[0] + m[0] + m[2])
		if (auto !== 'X') toile[1] = Math.max(toile[1], e[1] + m[1] + m[3])
	}
	n.toile = [n.bl, n.bh] = [Math.max(toile[0], n.l), Math.max(toile[1], n.h)]
	disposer(n, false)
	const p = v(n, 'CanvasPosition')
	n.deroule = [borne(p[0], 0, n.bl - n.l), borne(p[1], 0, n.bh - n.h)].map(arrondi)
}
// Du repère de chaque parent à l'écran
function situer(n) {
	const cos = Math.cos(n.angle), sin = Math.sin(n.angle), [dx, dy] = n.deroule ?? [0, 0]
	const range = deco(n, 'UIListLayout') ?? deco(n, 'UIGridLayout') // une liste ignore la rotation de ses objets
	for (const e of n.enfants) {
		const [l, h] = taille(e)
		const x = (e.x - dx + l / 2 - n.l / 2) * n.s, y = (e.y - dy + h / 2 - n.h / 2) * n.s
		e.cx = n.cx + x * cos - y * sin
		e.cy = n.cy + x * sin + y * cos
		e.angle = n.angle + (range ? 0 : (v(e, 'Rotation') * Math.PI) / 180)
		e.texte = texteDe(e)
		situer(e)
	}
}

// Pose tous les écrans d'un joueur : d'abord les BillboardGui (du plus loin au plus près), puis les ScreenGui par DisplayOrder.
// camera : { c: 12 nombres de CFrame:GetComponents(), f: champ vertical en degrés }
function poser(arbre, W, H, camera) {
	tous = []
	const racine = preparer(arbre, null)
	const guis = [].concat(...['BillboardGui', 'ScreenGui'].map((c) => racine.deco[c] ?? []))
	const poses = guis.filter((g) => {
		if (g.c === 'BillboardGui') return flotter(g, W, H, camera)
		// shortcut: l'encoche des téléphones n'est pas simulée, à ajouter si un écran se colle aux bords
		const haut = g.p.IgnoreGuiInset || ['DeviceSafeInsets', 'None'].includes(g.p.ScreenInsets) ? 0 : BARRE
		return loger(g, W, H - haut, W / 2, (H + haut) / 2)
	})
	return poses.sort((a, b) => (b.loin ?? 0) - (a.loin ?? 0) || v(a, 'DisplayOrder') - v(b, 'DisplayOrder'))
}
function loger(g, L, H, cx, cy) {
	Object.assign(g, { s: g.propre, l: L / g.propre, h: H / g.propre, cx, cy })
	g.bl = g.l
	g.bh = g.h
	disposer(g, false)
	situer(g)
	return true
}
function flotter(g, W, H, camera) {
	const t = v(g, 'Size')
	if (!camera) return !t[0] && !t[2] && loger(g, t[1], t[3], 0, 0) // sans caméra on ne connaît que les tailles en pixels
	const c = camera.c, d = [0, 1, 2].map((i) => g.monde[i] - c[i])
	const p = [0, 1, 2].map((i) => c[3 + i] * d[0] + c[6 + i] * d[1] + c[9 + i] * d[2] + (g.p.StudsOffset?.[i] ?? 0))
	const max = g.p.MaxDistance || Infinity
	if (p[2] > -0.1 || Math.hypot(...d) > max) return false
	const parStud = H / 2 / Math.tan((camera.f * Math.PI) / 360) / -p[2] // pixels par stud à cette distance
	const l = deUDim(t, parStud), h = t[2] * parStud + t[3], o = g.p.SizeOffset ?? [0, 0]
	g.loin = -p[2]
	return loger(g, l, h, W / 2 + p[0] * parStud + o[0] * l, H / 2 - p[1] * parStud - o[1] * h)
}

// 3. Texte
const POLICES = {} // famille Roblox → graisse → { nom, ratio, haut }, rempli par ecran.mjs
const regle = document.createElement('canvas').getContext('2d')
const lettresDe = new Intl.Segmenter('fr', { granularity: 'grapheme' })
const largeurs = new Map()
const blanc = (c) => c.g === ' ' || c.g === '\t'

// Sans la graisse demandée, Roblox prend le gras de la famille à partir de 600, sinon le normal ; et il épaissit lui-même.
function police(f) {
	let famille = POLICES[f.famille]
	if (!famille) {
		avertis.add(`police ${f.famille} absente de blender/polices : remplacée`)
		famille = Object.values(POLICES)[0]
	}
	const g = famille[f.graisse] ? f.graisse : f.graisse >= 600 && famille[700] ? 700 : famille[400] ? 400 : Object.keys(famille)[0]
	return { ...famille[g], gras: f.graisse >= 600 && g < 600, penche: f.style === 'Italic' }
}
const css = (st, px) => `${st.penche ? 'italic ' : ''}${px}px "${st.nom}", "Noto Color Emoji", "DejaVu Sans"`

// Les lettres d'un morceau de même style, avec leur avance pour une police de 1 px (crénage compris)
function lettrer(t, st) {
	const cle = st.nom + t
	if (!largeurs.has(cle)) {
		regle.font = css({ nom: st.nom }, 1000)
		const large = (t) => regle.measureText(t).width / 1000
		let vu = ''
		const suite = [...lettresDe.segment(t)].map(({ segment: g }) => ({ g, x: large((vu += g)) - large(g) }))
		largeurs.set(cle, suite.map(({ g, x }, i) => ({ g, a: (suite[i + 1]?.x ?? large(t)) - x })))
	}
	return largeurs.get(cle).map((c) => ({ ...c, st }))
}
const COULEUR = (t) => (/^#[\da-f]{6}$/i.test(t) ? t.slice(1) : t.match(/\d+/g).map((x) => (+x).toString(16).padStart(2, '0')).join(''))
const BALISES = {
	b: () => ({ graisse: 700 }), i: () => ({ style: 'Italic' }), u: () => ({ souligne: true }), s: () => ({ barre: true }),
	uc: () => ({ majuscules: true }), uppercase: () => ({ majuscules: true }),
	font: (a) => ({
		...(a.color && { couleur: COULEUR(a.color) }), ...(a.size && { corps: +a.size }), ...(a.transparency && { trans: +a.transparency }),
		...(a.weight && { graisse: { regular: 400, medium: 500, semibold: 600, bold: 700, extrabold: 800, heavy: 900 }[a.weight.toLowerCase()] ?? +a.weight }),
		...(a.face && { famille: a.face }), ...(a.family && { famille: a.family.replace(/.*\/|\.json$/g, '') }),
	}),
	stroke: (a) => ({ contour: { couleur: COULEUR(a.color ?? '#000000'), trait: +(a.thickness ?? 1), trans: +(a.transparency ?? 0) } }),
}
const ENTITES = { lt: '<', gt: '>', amp: '&', quot: '"', apos: "'" }
// Texte riche → morceaux { t, st }. Une balise mal écrite et Roblox montre la source : on rend alors null.
function riche(source, base) {
	const pile = [{ st: base }], morceaux = []
	let reste = source
	while (reste) {
		const m = /^(?:<(\/?)([a-z][\w:.-]*)((?:\s+[\w:.-]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*(\/?)>|&(\w+);|[^<&]+|&)/i.exec(reste)
		if (!m) return null
		reste = reste.slice(m[0].length)
		const [tout, ferme, nom, attributs, seule, entite] = m
		const { st } = pile[pile.length - 1]
		if (!nom) morceaux.push({ t: ENTITES[entite] ?? tout, st })
		else if (ferme) {
			if (pile.length < 2 || pile.pop().nom !== nom) return null
		} else if (nom === 'br') {
			morceaux.push({ t: '\n', st })
			if (!seule) pile.push({ nom, st })
		} else if (!seule) {
			const a = {}
			for (const [, cle, x, y] of attributs.matchAll(/([\w:.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/g)) a[cle] ??= x ?? y
			if (!BALISES[nom]) avertis.add(`balise de texte <${nom}> non dessinée`)
			pile.push({ nom, st: { ...st, ...BALISES[nom]?.(a) } })
		}
	}
	return pile.length === 1 ? morceaux : null
}
function lire(n) {
	const base = { ...v(n, 'FontFace') }
	const texte = v(n, 'Text') || (n.c === 'TextBox' ? (n.p.PlaceholderText ?? '') : '')
	if (n.c === 'TextBox' && !v(n, 'Text')) base.couleur = n.p.PlaceholderColor3 ?? 'B2B2B2'
	const morceaux = (n.p.RichText && riche(texte, base)) || [{ t: texte, st: base }]
	return morceaux.flatMap(({ t, st }) => lettrer(st.majuscules ? t.toUpperCase() : t, { ...st, ...police(st) }))
}

// Coupe les lettres en lignes d'au plus « large » pixels. Un mot passe à la ligne s'il y tient mieux, sinon il est coupé.
// corps(st) : hauteur de ligne d'un style, en pixels ; la police en fait un de plus que la ligne.
const em = (st, corps) => (corps(st) + 1) / st.ratio
function couper(lettres, corps, large) {
	const w = lettres.map((c) => c.a * em(c.st, corps))
	const t = { lignes: [], casse: false }
	const finir = (a, b) => {
		const S = Math.max(...lettres.slice(a, Math.max(b, a + 1)).map((c) => corps(c.st)), lettres[a] ? 0 : corps(lettres[a - 1].st))
		let fin = b
		while (fin > a && blanc(lettres[fin - 1])) fin-- // les espaces de fin de ligne ne comptent pas
		t.lignes.push({ a, b, S, l: w.slice(a, fin).reduce((x, y) => x + y, 0) })
	}
	let debut = 0, x = 0, i = 0
	while (i < lettres.length) {
		if (lettres[i].g === '\n') {
			finir(debut, i++)
			debut = i
			x = 0
			continue
		}
		let j = i, espace = 0, k, mot = 0
		while (j < lettres.length && blanc(lettres[j])) espace += w[j++]
		for (k = j; k < lettres.length && !blanc(lettres[k]) && lettres[k].g !== '\n'; k++) mot += w[k]
		if (!mot || x + espace + mot <= large + 1e-3) {
			x += espace + mot
			i = k
			continue
		}
		const tient = (reste) => {
			let q = j
			while (q < k && (reste -= w[q]) >= -1e-3) q++
			return q - j
		}
		const ici = tient(large - x - espace)
		if (j > debut && tient(large) > ici) {
			finir(debut, j)
			i = debut = j
		} else {
			t.casse = true
			finir(debut, (i = Math.max(j + ici, debut + 1)))
			debut = i
		}
		x = 0
	}
	finir(debut, lettres.length)
	return t
}
// Mesure un texte pour une largeur donnée, en pixels d'écran
function essayer(n, S, large) {
	const base = v(n, 'TextSize')
	const corps = (st) => (!st.corps ? S : n.p.TextScaled ? Math.round((S * st.corps) / base) : Math.floor(st.corps * n.s))
	const t = couper((n.lettres ??= lire(n)), corps, large)
	t.l = Math.max(...t.lignes.map((g) => g.l))
	let haut = 0
	for (const g of t.lignes) {
		g.y = Math.floor(haut)
		haut += g.S * v(n, 'LineHeight')
	}
	return Object.assign(t, { corps, S, h: haut, zoom: 1 })
}
function corpsFixe(n) {
	const p = deco(n, 'UITextSizeConstraint')?.p
	const S = Math.floor(v(n, 'TextSize') * n.s + 1e-4)
	return p ? borne(S, Math.floor(p.MinTextSize ?? 1), Math.floor(p.MaxTextSize ?? 100)) : S
}
function mesurerTexte(n, large) {
	if (!v(n, 'Text')) return [0, 0]
	const t = essayer(n, corpsFixe(n), n.p.TextWrapped ? large * n.s : Infinity)
	return [Math.ceil(t.l - 1e-3) / n.s, Math.ceil(t.h - 1e-3) / n.s]
}
// Le texte tel qu'il s'affiche dans la boîte finale de n
function texteDe(n) {
	if (!TEXTES.has(n.c) || !(n.lettres ??= lire(n)).length) return null
	const m = marges(n, n.l, n.h), l = (n.l - m[0] - m[2]) * n.s, h = (n.h - m[1] - m[3]) * n.s
	const tient = (t, z = 1) => !t.casse && t.l * z <= l + 1e-3 && t.h * z <= h + 1e-3
	let racine = n, t
	while (racine.parent?.parent) racine = racine.parent
	if (n.p.TextScaled && racine.c === 'BillboardGui') {
		// Dans un BillboardGui, le texte est composé à 100 puis réduit : 0,99 fois la plus grande réduction qui tient
		let bas = 0, haut = 1
		for (let i = 0; i < 12; i++) {
			const z = (bas + haut) / 2
			if (tient(essayer(n, 100, l / z), z)) bas = z
			else haut = z
		}
		t = Object.assign(essayer(n, 100, l / (bas || 1)), { zoom: bas * 0.99 })
	} else if (n.p.TextScaled) {
		const p = deco(n, 'UITextSizeConstraint')?.p, min = Math.floor(p?.MinTextSize ?? 1)
		let S = Math.min(100, Math.floor(p?.MaxTextSize ?? 100))
		while (S > min && !tient((t = essayer(n, S, l)))) S--
		if (S < 3) S = 1
		t = essayer(n, S, l)
	} else t = essayer(n, corpsFixe(n), n.p.TextWrapped ? l : Infinity)
	Object.assign(t, { m, large: l, haut: h, vues: t.lignes.length })
	// À la ligne, Roblox ne montre pas une ligne qui dépasse en bas.
	if (t.zoom === 1 && (n.p.TextWrapped || n.p.TextScaled)) t.vues = t.lignes.filter((g) => g.y + g.S <= h + 1e-3).length
	t.raccourci = v(n, 'TextTruncate') !== 'None' && (t.vues < t.lignes.length || t.l > l + 1)
	return t
}

// 4. Dessin. k : pixels de l'image pour un pixel d'écran ; r : le cadre de l'objet dans l'image ; u : son échelle (s * k).
const rgba = (hex, a) => `rgba(${[0, 2, 4].map((i) => parseInt(hex.slice(i, i + 2), 16))},${a})`
const parZ = (t = []) => t.slice().sort((a, b) => v(a, 'ZIndex') - v(b, 'ZIndex'))
const long = (udim, base, u) => (udim ? udim[0] * base + udim[1] * u : 0)

// Pose le repère de n et rend son cadre. Un objet droit s'arrondit au pixel ; un objet tourné se dessine autour de son centre.
function cadrer(ctx, n, k) {
	const l = n.l * n.s * k, h = n.h * n.s * k, cos = Math.cos(n.angle), sin = Math.sin(n.angle)
	if (cos > 0.999999) {
		ctx.setTransform(1, 0, 0, 1, 0, 0)
		const [x, y, x2, y2] = [n.cx * k - l / 2, n.cy * k - h / 2, n.cx * k + l / 2, n.cy * k + h / 2].map(arrondi)
		return { x, y, l: x2 - x, h: y2 - y, droit: true }
	}
	ctx.setTransform(cos, sin, -sin, cos, n.cx * k, n.cy * k)
	return { x: -l / 2, y: -h / 2, l, h }
}
// ClipsDescendants de tous les parents. Un cadre tourné ne coupe rien.
function decouper(ctx, n, k) {
	for (; n; n = n.parent) {
		if (n.angle || !(n.p.ClipsDescendants ?? (n.c === 'ScrollingFrame' || n.c === 'CanvasGroup'))) continue
		const r = cadrer(ctx, n, k)
		ctx.beginPath()
		ctx.rect(r.x, r.y, r.l, r.h)
		ctx.clip()
	}
}
function coinDe(n, r, u) {
	const p = deco(n, 'UICorner')?.p, cote = Math.min(r.l, r.h)
	return p ? borne(long(p.CornerRadius ?? [0, 8], cote, u), 0, cote / 2) : 0
}
// Le cadre, agrandi de « plus » de chaque côté
function forme(ctx, r, coin, plus = 0, plusY = plus) {
	ctx.roundRect(r.x - plus, r.y - plusY, Math.max(0, r.l + 2 * plus), Math.max(0, r.h + 2 * plusY), Math.max(0, coin))
}
// Une couleur unie, ou multipliée par un UIGradient. Roblox mélange les carrés des couleurs, et l'opacité tout droit.
function encre(ctx, hex, trans, degrade, r) {
	if (!degrade) return rgba(hex, 1 - trans)
	const { Color: C = [[0, 'FFFFFF'], [1, 'FFFFFF']], Transparency: T = [[0, 0], [1, 0]], Rotation = 0, Offset = [0, 0] } = degrade.p
	const a = (Rotation * Math.PI) / 180, cos = Math.cos(a), sin = Math.sin(a), demi = (Math.abs(cos) * r.l + Math.abs(sin) * r.h) / 2
	const cx = r.x + r.l * (0.5 + Offset[0]), cy = r.y + r.h * (0.5 + Offset[1])
	const g = ctx.createLinearGradient(cx - cos * demi, cy - sin * demi, cx + cos * demi, cy + sin * demi)
	const entre = (suite, t, f) => {
		const i = Math.max(1, suite.findIndex(([q]) => q >= t)), [t0, a] = suite[i - 1], [t1, b] = suite[i]
		return f(a, b, t1 > t0 ? borne((t - t0) / (t1 - t0), 0, 1) : 1)
	}
	const canal = (h, i) => parseInt(h.slice(2 * i, 2 * i + 2), 16) / 255
	for (const t of new Set([...C, ...T].map(([q]) => q).concat(Array.from({ length: 17 }, (_, i) => i / 16)))) {
		const c = [0, 1, 2].map((i) => Math.round(255 * canal(hex, i) * entre(C, t, (a, b, x) => Math.sqrt(canal(a, i) ** 2 * (1 - x) + canal(b, i) ** 2 * x))))
		g.addColorStop(t, `rgba(${c},${(1 - trans) * (1 - entre(T, t, (a, b, x) => a + (b - a) * x))})`)
	}
	return g
}
// UIShadow d'un cadre : l'ombre seule, grâce à une forme dessinée loin hors de l'image
function ombrer(ctx, o, r, coin, u) {
	const p = o.p, cote = Math.min(r.l, r.h), e = p.Spread ?? [0, 0, 0, 0], d = p.Offset ?? [0, 0, 0, 0], LOIN = 20000
	const [ex, ey] = [long(e, r.l, u), long(e.slice(2), r.h, u)]
	const q = { ...r, x: r.x + long(d, r.l, u), y: r.y + long(d.slice(2), r.h, u) }
	ctx.save()
	ctx.beginPath()
	if (p.Inset) forme(ctx, r, coin)
	else if (p.ShowBehindParent === false) {
		ctx.rect(-LOIN, -LOIN, 2 * LOIN, 2 * LOIN)
		forme(ctx, r, coin)
	}
	if (p.Inset || p.ShowBehindParent === false) ctx.clip('evenodd')
	const m = ctx.getTransform()
	ctx.setTransform(m.a, m.b, m.c, m.d, m.e - LOIN, m.f)
	ctx.shadowOffsetX = LOIN
	ctx.shadowBlur = Math.max(0, long(p.BlurRadius, cote, u))
	ctx.shadowColor = rgba(p.Color ?? '000000', 1 - (p.Transparency ?? 0))
	ctx.beginPath()
	if (p.Inset) {
		ctx.rect(r.x - r.l - 999, r.y - r.h - 999, 3 * r.l + 1998, 3 * r.h + 1998)
		forme(ctx, q, coin && coin - ex, -ex, -ey)
	} else forme(ctx, q, coin && coin + ex, ex, ey)
	ctx.fill('evenodd')
	ctx.restore()
}
function contourner(ctx, s, r, coin, u) {
	const p = s.p, cote = Math.min(r.l, r.h)
	const trait = (p.Thickness ?? 1) * (p.StrokeSizingMode === 'ScaledSize' ? cote : u)
	const plus = { Outer: 0.5, Center: 0, Inner: -0.5 }[p.BorderStrokePosition ?? 'Outer'] * trait + long(p.BorderOffset, cote, u)
	const angle = !coin && (p.LineJoinMode ?? 'Round') !== 'Round'
	ctx.beginPath()
	if (angle) ctx.rect(r.x - plus, r.y - plus, r.l + 2 * plus, r.h + 2 * plus)
	else forme(ctx, r, coin + plus, plus) // autour d'un coin carré, un contour « Round » s'arrondit quand même
	ctx.lineWidth = trait
	ctx.lineJoin = angle ? p.LineJoinMode.toLowerCase() : 'round'
	ctx.strokeStyle = encre(ctx, p.Color ?? '000000', p.Transparency ?? 0, deco(s, 'UIGradient'), r)
	if (trait > 0) ctx.stroke()
}

const erf = (x) => 1 - 1 / (1 + 0.278393 * x + 0.230389 * x * x + 0.000972 * x ** 3 + 0.078108 * x ** 4) ** 4
function ecrire(ctx, n, r, u, k) {
	const t = n.texte
	if (!t?.vues) return
	const net = r.droit ? arrondi : (x) => x, z = k * t.zoom, degrade = deco(n, 'UIGradient')
	const [ox, oy] = r.droit ? [n.cx * k - (n.l * u) / 2, n.cy * k - (n.h * u) / 2] : [r.x, r.y]
	const x0 = ox + t.m[0] * u, y0 = oy + t.m[1] * u, large = t.large * k, fin = t.lignes[t.vues - 1]
	const y1 = net(y0 + (t.haut * k - (fin.y + fin.S) * z) * { Top: 0, Center: 0.5, Bottom: 1 }[v(n, 'TextYAlignment')])
	const max = v(n, 'MaxVisibleGraphemes'), pas = []
	for (const g of t.lignes.slice(0, t.vues)) {
		const l = g.l * z, cote = v(n, 'TextXAlignment'), y = y1 + net(g.y * z)
		const coupe = t.raccourci && (g === fin || l > large)
		let x = coupe || cote === 'Left' ? net(x0) : cote === 'Right' ? net(x0 + large) - net(l) : net(x0 + large / 2) - Math.floor(l / 2)
		const suite = n.lettres.slice(g.a, g.b), grand = suite.reduce((a, b) => (b.st && t.corps(b.st) > t.corps(a.st) ? b : a), suite[0])
		const pied = grand && y + net(em(grand.st, t.corps) * grand.st.haut * z), debut = pas.length
		const points = coupe && grand && lettrer('…', grand.st)[0]
		let avance = 0
		const poserLettre = (c) => {
			const px = em(c.st, t.corps) * z
			pas.push({ g: c.g, st: c.st, x: x + net(avance), y: pied, px, l: c.a * px, haut: y, S: g.S * z })
			avance += c.a * px
		}
		for (const [i, c] of suite.entries()) {
			if (max >= 0 && pas.length >= max) break
			if (points && avance + (c.a + points.a) * em(c.st, t.corps) * z > large) {
				let q = i
				if (v(n, 'TextTruncate') === 'AtEnd' && !blanc(c)) while (q > 0 && !blanc(suite[q - 1])) q-- // pas de mot entamé
				if (q) pas.length = debut + q
				const der = pas[pas.length - 1]
				avance = pas.length > debut ? der.x - x + der.l : 0
				break
			}
			poserLettre(c)
		}
		if (points) poserLettre(points)
	}
	const chaque = (f) => {
		for (const c of pas) {
			if (blanc(c)) continue
			ctx.font = css(c.st, c.px)
			f(c)
		}
	}
	const cerner = (couleur, trait) => {
		ctx.strokeStyle = couleur
		ctx.lineWidth = 2 * trait
		return (c) => ctx.strokeText(c.g, c.x, c.y)
	}
	for (const { p } of parZ(n.deco.UIShadow).filter((o) => o.p.Mode === 'Text')) {
		const d = p.Offset ?? [0, 0, 0, 0], dx = long(d, r.l, u), dy = long(d.slice(2), r.h, u), flou = long(p.BlurRadius, Math.min(r.l, r.h), u)
		const S = t.S * z, clair = 1 - (p.Transparency ?? 0), couleur = p.Color ?? '000000'
		ctx.save()
		ctx.translate(dx, dy)
		if (flou <= 0) chaque((c) => ((ctx.fillStyle = rgba(couleur, clair)), ctx.fillText(c.g, c.x, c.y)))
		else {
			// Un halo tiré du contour de chaque lettre : Roblox ne floute pas le texte. Ici, dix traits de plus en plus fins.
			const loin = Math.min(3 * flou, (22.5 * S) / (t.S * t.zoom < 56 ? 34 : 56)), etale = (flou / 2) * Math.SQRT2
			const force = clair * erf((0.15 * S) / etale) * erf((0.3 * S) / etale)
			const vise = (i) => { const x = (i - 0.5) / 20; return force * x * x * (3 - 2 * x) }
			chaque((c) => {
				for (let i = 1; i <= 10; i++) cerner(rgba(couleur, 1 - (1 - vise(i)) / (1 - (i > 1 ? vise(i - 1) : 0))), loin * (1.1 - i / 10))(c)
			})
		}
		ctx.restore()
	}
	for (const s of parZ(n.deco.UIStroke).filter((s) => s.p.ApplyStrokeMode !== 'Border')) {
		const trait = (s.p.Thickness ?? 1) * (s.p.StrokeSizingMode === 'ScaledSize' ? t.S * z : u)
		ctx.lineJoin = (s.p.LineJoinMode ?? 'Round').toLowerCase()
		chaque(cerner(encre(ctx, s.p.Color ?? '000000', s.p.Transparency ?? 0, deco(s, 'UIGradient') ?? degrade, r), trait))
	}
	ctx.lineJoin = 'round'
	chaque((c) => c.st.contour && cerner(rgba(c.st.contour.couleur, 1 - c.st.contour.trans), c.st.contour.trait * k)(c))
	const ancien = v(n, 'TextStrokeTransparency')
	if (ancien < 1) {
		ctx.fillStyle = rgba(v(n, 'TextStrokeColor3'), 1 - ancien)
		for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) chaque((c) => ctx.fillText(c.g, c.x + dx * k, c.y + dy * k))
	}
	chaque((c) => {
		ctx.fillStyle = encre(ctx, c.st.couleur ?? v(n, 'TextColor3'), c.st.trans ?? v(n, 'TextTransparency'), degrade, r)
		ctx.fillText(c.g, c.x, c.y)
		if (c.st.gras) {
			ctx.strokeStyle = ctx.fillStyle
			ctx.lineWidth = c.px / 32
			ctx.strokeText(c.g, c.x, c.y)
		}
		const trait = Math.ceil(c.S / 20)
		if (c.st.souligne) ctx.fillRect(c.x, c.haut + c.S - trait, c.l + 1, trait)
		if (c.st.barre) ctx.fillRect(c.x, c.haut + Math.ceil(c.S / 2) + 1, c.l + 1, trait)
	})
}

// Une image du jeu : la case demandée, teintée (chaque couleur multipliée), étirée d'un bloc ou en neuf morceaux.
function peindreImage(ctx, n, r, u) {
	const p = n.p, teinte = p.ImageColor3 ?? 'FFFFFF', image = (IMAGES[p.ImageContent + teinte] ??= teinter(IMAGES[p.ImageContent], teinte))
	const [x, y] = p.ImageRectOffset ?? [0, 0], [l, h] = p.ImageRectSize?.[0] && p.ImageRectSize[1] ? p.ImageRectSize : [image.width, image.height]
	ctx.globalAlpha = 1 - v(n, 'ImageTransparency')
	ctx.imageSmoothingQuality = 'high'
	if (p.ScaleType === 'Slice') {
		const [g, t, d, b] = p.SliceCenter, e = (p.SliceScale ?? 1) * u, toile = new OffscreenCanvas(Math.ceil(r.l), Math.ceil(r.h)), c = toile.getContext('2d')
		const X = [[0, 0], [g, g * e], [d, r.l - (l - d) * e], [l, r.l]], Y = [[0, 0], [t, t * e], [b, r.h - (h - b) * e], [h, r.h]]
		c.imageSmoothingQuality = 'high'
		for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) {
			const [a, A] = [X[i], X[i + 1]], [o, O] = [Y[j], Y[j + 1]], [px, py, qx, qy] = [a[1], o[1], A[1], O[1]].map(Math.round)
			c.drawImage(image, x + a[0], y + o[0], A[0] - a[0], O[0] - o[0], px, py, qx - px, qy - py)
		}
		ctx.drawImage(toile, r.x, r.y)
	} else ctx.drawImage(image, x, y, l, h, r.x, r.y, r.l, r.h)
	ctx.globalAlpha = 1
}
function teinter(image, hex) {
	if (hex === 'FFFFFF') return image
	const toile = new OffscreenCanvas(image.width, image.height), c = toile.getContext('2d')
	c.drawImage(image, 0, 0)
	c.globalCompositeOperation = 'multiply'
	c.fillStyle = '#' + hex
	c.fillRect(0, 0, image.width, image.height)
	c.globalCompositeOperation = 'destination-in'
	c.drawImage(image, 0, 0)
	return toile
}

// L'objet seul, sans ses enfants : ombre, fond, bord, image, texte, contour
function peindre(ctx, n, k) {
	ctx.save()
	decouper(ctx, n.parent, k)
	const r = cadrer(ctx, n, k), u = n.s * k, coin = coinDe(n, r, u), trans = v(n, 'BackgroundTransparency')
	const ombres = parZ(n.deco.UIShadow).filter((o) => o.p.Mode !== 'Text')
	for (const o of ombres) if (!o.p.Inset) ombrer(ctx, o, r, coin, u)
	const remplir = (hex, t) => {
		ctx.beginPath()
		forme(ctx, r, coin)
		ctx.fillStyle = encre(ctx, hex, t, deco(n, 'UIGradient'), r)
		ctx.fill()
	}
	const bord = v(n, 'BorderSizePixel') * k
	if (trans < 1 && bord > 0 && !deco(n, 'UICorner')) {
		ctx.strokeStyle = rgba(v(n, 'BorderColor3'), 1 - trans)
		ctx.lineWidth = bord
		ctx.strokeRect(r.x - bord / 2, r.y - bord / 2, r.l + bord, r.h + bord)
	}
	if (trans < 1) remplir(v(n, 'BackgroundColor3'), trans)
	// Une image de Roblox n'est pas sur ce disque : un rectangle neutre à sa place. Une scène 3D, elle, a été rendue par Blender.
	if (IMAGES[n.p.ImageContent]) peindreImage(ctx, n, r, u)
	else if (VUES[n.p.vue]) ctx.drawImage(VUES[n.p.vue], r.x, r.y, r.l, r.h)
	else if (n.p.Image || n.c === 'ViewportFrame' || n.c === 'VideoFrame') remplir('9A9AB8', 1 - 0.6 * (1 - v(n, 'ImageTransparency')))
	for (const o of ombres) if (o.p.Inset) ombrer(ctx, o, r, coin, u)
	if (n.p.ClipsDescendants && !n.angle) {
		ctx.save()
		ctx.beginPath()
		ctx.rect(r.x, r.y, r.l, r.h)
		ctx.clip()
		ecrire(ctx, n, r, u, k)
		ctx.restore()
	} else ecrire(ctx, n, r, u, k)
	for (const s of parZ(n.deco.UIStroke)) if (s.p.ApplyStrokeMode === 'Border' || !TEXTES.has(n.c)) contourner(ctx, s, r, coin, u)
	ctx.restore()
}
function peindreBarres(ctx, n, k) {
	if (n.p.ScrollingEnabled === false) return
	ctx.save()
	decouper(ctx, n.parent, k)
	const r = cadrer(ctx, n, k), e = Math.ceil(v(n, 'ScrollBarThickness') * n.s) * k, u = n.s * k
	ctx.fillStyle = rgba(v(n, 'ScrollBarImageColor3'), 1 - v(n, 'ScrollBarImageTransparency'))
	for (const i of [0, 1]) {
		const vu = [n.l, n.h][i], tout = n.toile[i]
		if (tout <= vu + 1e-3 || n.p.ScrollingDirection === 'YX'[i]) continue
		const pouce = Math.max(2 * v(n, 'ScrollBarThickness') + 1, Math.round((vu * vu) / tout))
		const debut = Math.floor((Math.max(0, vu - pouce) * n.deroule[i]) / (tout - vu)) * u
		ctx.beginPath()
		if (i) ctx.roundRect(r.x + r.l - e, r.y + debut, e, pouce * u, e / 2)
		else ctx.roundRect(r.x + debut, r.y + r.h - e, pouce * u, e, e / 2)
		ctx.fill()
	}
	ctx.restore()
}
// Un CanvasGroup est dessiné à part, puis posé d'un bloc avec sa transparence et ses coins.
function peindreGroupe(ctx, n, suite, k) {
	const toile = new OffscreenCanvas(ctx.canvas.width, ctx.canvas.height)
	peindreSuite(toile.getContext('2d'), suite, k)
	ctx.save()
	decouper(ctx, n.parent, k)
	const r = cadrer(ctx, n, k)
	ctx.beginPath()
	forme(ctx, r, coinDe(n, r, n.s * k))
	ctx.clip()
	ctx.setTransform(1, 0, 0, 1, 0, 0)
	ctx.globalAlpha = 1 - v(n, 'GroupTransparency')
	ctx.drawImage(toile, 0, 0)
	ctx.restore()
}

// Ordre du dessin. « Sibling » : chaque objet puis ses enfants, triés par ZIndex. « Global » (le défaut d'un ScreenGui créé
// par un script) : tout l'écran trié par ZIndex, une fenêtre peut donc passer devant son propre contenu.
function suiteDe(g) {
	const descendre = (n) => parZ(n.enfants).flatMap((e) =>
		e.c === 'CanvasGroup' ? [{ n: e, groupe: [{ n: e }, ...descendre(e)] }] : [{ n: e }, ...descendre(e), ...(e.c === 'ScrollingFrame' ? [{ n: e, barres: true }] : [])])
	if (g.p.ZIndexBehavior === 'Sibling') return descendre(g)
	const tout = (n) => n.enfants.flatMap((e) => [e, ...tout(e)])
	return parZ(tout(g)).flatMap((n) => (n.c === 'ScrollingFrame' ? [{ n }, { n, barres: true }] : [{ n }]))
}
function peindreSuite(ctx, suite, k) {
	for (const { n, groupe, barres } of suite) {
		if (groupe) peindreGroupe(ctx, n, groupe, k)
		else if (barres) peindreBarres(ctx, n, k)
		else peindre(ctx, n, k)
	}
}

// Ce que Roblox ajoute lui-même. Manche et saut : tailles lues dans ses scripts (DynamicThumbstick, TouchJump), pour un écran couché.
// Barre du haut : 44 pixels de haut, de 12 à 56 ; la largeur des boutons est approchée.
function commandes(W, H) {
	const petit = Math.min(W, H) <= 500
	return {
		manche: petit ? { x: 66, y: H - 56, r: 37 } : { x: 132, y: H - 112, r: 74 },
		saut: petit ? { x: W - 60, y: H - 55, r: 35 } : { x: W - 110, y: H - 150, r: 60 },
	}
}
const parDessus = (g) => v(g, 'DisplayOrder') > 0 // devant le manche et le saut, que Roblox met dans un ScreenGui d'ordre 0
function rond(ctx, { x, y, r }, couleur) {
	ctx.beginPath()
	ctx.arc(x, y, r, 0, 7)
	ctx.fillStyle = couleur
	ctx.fill()
}
function dessinerBarre(ctx, k) {
	ctx.setTransform(k, 0, 0, k, 0, 0)
	rond(ctx, { x: 38, y: 34, r: 22 }, 'rgba(18,18,21,.7)')
	ctx.beginPath()
	ctx.roundRect(70, 12, 92, 44, 22)
	ctx.fill()
	for (const x of [38, 96, 136]) rond(ctx, { x, y: 34, r: 7 }, 'rgba(255,255,255,.85)')
}
function dessinerCommandes(ctx, W, H, k) {
	ctx.setTransform(k, 0, 0, k, 0, 0)
	const { manche, saut } = commandes(W, H)
	rond(ctx, manche, 'rgba(200,200,210,.35)')
	rond(ctx, { ...manche, r: manche.r / 2 }, 'rgba(255,255,255,.45)')
	rond(ctx, saut, 'rgba(200,200,210,.4)')
	ctx.beginPath()
	ctx.moveTo(saut.x - saut.r * 0.35, saut.y + saut.r * 0.15)
	ctx.lineTo(saut.x, saut.y - saut.r * 0.25)
	ctx.lineTo(saut.x + saut.r * 0.35, saut.y + saut.r * 0.15)
	ctx.strokeStyle = 'rgba(255,255,255,.8)'
	ctx.lineWidth = saut.r * 0.13
	ctx.stroke()
}
// Tout l'écran d'un joueur, sur fond transparent. o : { L, H, k, camera, telephone }
function dessiner(arbre, o) {
	const toile = Object.assign(document.createElement('canvas'), { width: Math.round(o.L * o.k), height: Math.round(o.H * o.k) })
	const ctx = toile.getContext('2d')
	const guis = poser(arbre, o.L, o.H, o.camera)
	for (const g of guis) if (!parDessus(g)) peindreSuite(ctx, suiteDe(g), o.k)
	if (o.telephone && arbre.p.TouchControlsEnabled !== false) dessinerCommandes(ctx, o.L, o.H, o.k)
	for (const g of guis) if (parDessus(g)) peindreSuite(ctx, suiteDe(g), o.k)
	dessinerBarre(ctx, o.k)
	return toile
}
// Un écran du décor (SurfaceGui) de L x H pixels
function poserSurface(arbre, L, H) {
	tous = []
	const g = deco(preparer({ c: 'PlayerGui', n: '', e: [arbre] }, null), 'SurfaceGui')
	loger(g, L, H, L / 2, H / 2)
	return g
}
function dessinerSurface(arbre, L, H, k) {
	const toile = Object.assign(document.createElement('canvas'), { width: Math.round(L * k), height: Math.round(H * k) })
	peindreSuite(toile.getContext('2d'), suiteDe(poserSurface(arbre, L, H)), k)
	return toile
}

// 5. Mesures pour les scripts qui lisent AbsoluteSize : [x, y, l, h] de chaque nœud, dans l'ordre de l'arbre (null : pas de cadre)
// D'une liste ou d'une grille, l et h disent AbsoluteContentSize : la place que prennent les objets qu'elle range.
function mesures(arbre, W, H) {
	poser(arbre, W, H)
	return tous.map((n) => n.etendue ? [0, 0, n.etendue[0] * n.parent.s, n.etendue[1] * n.parent.s] : (n.cx === undefined ? null : [n.cx - (n.l * n.s) / 2, n.cy - (n.h * n.s) / 2 - BARRE, n.l * n.s, n.h * n.s]))
}

// 6. Défauts d'une interface sur un écran de W x H, ou d'un écran du décor : [{ objet, genre, detail }]
const boite = (n) => ({ x: n.cx - (n.l * n.s) / 2, y: n.cy - (n.h * n.s) / 2, l: n.l * n.s, h: n.h * n.s })
const aire = (r) => r.l * r.h
const croiser = (a, b) => {
	const x = Math.max(a.x, b.x), y = Math.max(a.y, b.y)
	return { x, y, l: Math.max(0, Math.min(a.x + a.l, b.x + b.l) - x), h: Math.max(0, Math.min(a.y + a.h, b.y + b.h) - y) }
}
const contient = (n, e) => { // e est-il dans n ?
	while (e && e !== n) e = e.parent
	return e === n
}
function nommer(n) {
	const citer = (o) => {
		const t = String(v(o, 'Text')).replace(/\s+/g, ' ')
		return `« ${t.length > 34 ? t.slice(0, 32) + '…' : t} »`
	}
	if (n.texte) return `${n.c} ${citer(n)}`
	const titre = n.nom === n.c && tous.find((o) => o.texte && contient(n, o)) // un cadre sans nom : son premier texte dira lequel c'est
	return titre ? `${n.c} de ${citer(titre)}` : `${n.c} ${n.nom}`
}
function verifier(arbre, W, H) {
	const defauts = [], objets = [], decor = arbre.c === 'SurfaceGui' // lui se lit de loin et ne se touche pas du pouce
	const plat = (s) => s.flatMap((o) => (o.groupe ? plat(o.groupe) : o.barres ? [] : [o.n]))
	for (const g of decor ? [poserSurface(arbre, W, H)] : poser(arbre, W, H)) {
		for (const n of plat(suiteDe(g))) {
			n.vue = boite(n) // ce que ses parents laissent voir
			for (let p = n.parent; p; p = p.parent) if (p.cx !== undefined && (p.p.ClipsDescendants ?? p.c === 'ScrollingFrame')) n.vue = croiser(n.vue, boite(p))
			n.flotte = g.c === 'BillboardGui' // au-dessus d'une tête : sa place dépend de la caméra
			n.dessus = parDessus(g)
			n.opaque = v(n, 'BackgroundTransparency') < 0.5
			if (aire(n.vue) >= 1) objets.push(n)
		}
	}
	const sert = (n) => TOUCHES.has(n.c) || n.texte
	const caches = new Set() // sous une fenêtre ouverte : rien à redire
	objets.forEach((n, i) => {
		if (sert(n) && !n.flotte && objets.slice(i + 1).some((d) => d.opaque && !contient(n, d) && !contient(d, n) && aire(croiser(n.vue, d.vue)) > 0.995 * aire(n.vue))) caches.add(n)
	})
	objets.forEach((n, i) => {
		const noter = (genre, detail) => defauts.push({ objet: nommer(n), genre, detail })
		const t = n.texte, b = boite(n), touche = TOUCHES.has(n.c)
		if (caches.has(n)) return
		if (t && v(n, 'TextTransparency') < 1) { // invisible : le mot d'un autocollant, que sa bande recopie
			const S = t.S * t.zoom, min = n.nom === 'Mot' ? 13 : 15 // « Mot » : le petit mot sous un dessin
			if (S < min && !decor) noter(`texte de moins de ${min} px`, `${+S.toFixed(1)} px`)
			if (t.raccourci) noter('texte raccourci par « … »', '')
			else if (t.vues < t.lignes.length) noter('texte coupé en bas', `${t.vues} ligne(s) visible(s) sur ${t.lignes.length}`)
			else if (t.h * t.zoom > t.haut + 1) noter('texte plus haut que sa boîte', `de ${Math.ceil(t.h * t.zoom - t.haut)} px`)
			if (!t.raccourci && t.l * t.zoom > t.large + 1) noter('texte plus large que sa boîte', `de ${Math.ceil(t.l * t.zoom - t.large)} px`)
			if (t.casse) noter('mot coupé en deux', '')
		}
		if (n.flotte) return
		const sorties = [['à gauche', -n.vue.x], ['en haut', -n.vue.y], ['à droite', n.vue.x + n.vue.l - W], ['en bas', n.vue.y + n.vue.h - H]].filter(([, d]) => d > 1)
		if ((sert(n) || n.opaque) && sorties.length) noter("sort de l'écran", sorties.map(([cote, d]) => `de ${Math.ceil(d)} px ${cote}`).join(', '))
		if (!sert(n)) return
		const devant = objets.slice(i + 1).filter((d) => d.opaque && !contient(n, d) && aire(croiser(n.vue, d.vue)) > 1)
		for (const d of devant) {
			if (devant.some((f) => f !== d && contient(f, d) && !contient(f, n))) continue // sa fenêtre est déjà citée
			const part = Math.max(1, Math.round((100 * aire(croiser(n.vue, d.vue))) / aire(n.vue)))
			noter(contient(d, n) ? 'caché derrière son propre cadre (ZIndex)' : 'recouvert en partie', `à ${part} % par ${nommer(d)}`)
		}
		if (!touche || decor) return
		if (Math.min(b.l, b.h) < 47.5) noter('bouton de moins de 48 px', `${Math.round(b.l)}x${Math.round(b.h)}`)
		if (n.vue.y < BARRE - 1 && n.vue.x < ROBLOX) noter('bouton sur les boutons de Roblox', `de ${Math.ceil(BARRE - n.vue.y)} px`)
		if (W <= 1024 && arbre.p.TouchControlsEnabled !== false) { // téléphone ou tablette : le pouce gauche tient le manche, le droit saute
			for (const [nom, c] of Object.entries(commandes(W, H))) {
				const d = c.r - Math.hypot(c.x - borne(c.x, n.vue.x, n.vue.x + n.vue.l), c.y - borne(c.y, n.vue.y, n.vue.y + n.vue.h))
				if (d > 1) noter(`bouton ${n.dessus ? 'sur' : 'sous'} ${nom === 'manche' ? 'le manche' : 'le bouton de saut'}`, `de ${Math.ceil(d)} px`)
			}
		}
		for (const d of objets.slice(i + 1)) {
			if (!TOUCHES.has(d.c) || caches.has(d) || contient(n, d) || contient(d, n)) continue
			const c = croiser(n.vue, d.vue)
			if (aire(c) <= 1 || objets.some((f) => f.opaque && contient(f, d) && !contient(f, n) && aire(croiser(c, f.vue)) > 0.995 * aire(c))) continue
			noter('deux boutons se touchent', `sur ${Math.round(c.l)}x${Math.round(c.h)} px avec ${nommer(d)}`)
		}
	})
	return defauts
}
