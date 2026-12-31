// Essais du dessin d'interface : des boîtes calculées à la main, ou relevées dans Studio. Lance : node essais/ecran.mjs
import assert from 'node:assert/strict'
import { ouvrir } from '../ecran.mjs'

const { navigateur, page } = await ouvrir()
const o = (c, p = {}, e = []) => ({ c, n: c, p, e })
const cadre = (p, e) => o('Frame', p, e)
const POLICE = { FontFace: { famille: 'FredokaOne', graisse: 400, style: 'Normal' } }
const texte = (Text, p, e) => o('TextLabel', { ...POLICE, Text, ...p }, e)
const px = (l, h) => [0, l, 0, h]
const ecran = (enfants, p) => ({ c: 'PlayerGui', n: 'PlayerGui', p: {}, e: [o('ScreenGui', p, enfants)] })
// Position et taille de chaque cadre, et place prise par chaque liste [0, 0, l, h], sur un écran de 800 x 600 (donc 800 x 542 sous la barre du haut)
async function boites(enfants, p) {
	const t = await page.evaluate((a) => mesures(a, 800, 600), ecran(enfants, p))
	return t.slice(2).filter(Boolean).map((b) => b.map((x) => Math.round(x * 100) / 100))
}
let nombre = 0
async function essai(nom, enfants, attendu, p) {
	assert.deepEqual(await boites(enfants, p), attendu, nom)
	nombre++
}

await essai('ancre en bas au milieu', [cadre({ Size: [0.5, 10, 0, 50], Position: [0.5, 0, 1, -10], AnchorPoint: [0.5, 1] })], [[195, 482, 410, 50]])
await essai('sans marge du haut', [cadre({ Size: [1, 0, 1, 0] })], [[0, -58, 800, 600]], { IgnoreGuiInset: true })
await essai('un réticule se place sur tout l’écran', [cadre({ Size: px(20, 20), Position: [0.5, 0, 0.5, 0], AnchorPoint: [0.5, 0.5] })], [[390, 232, 20, 20]], { ScreenInsets: 'DeviceSafeInsets' })
await essai('taille bornée, puis proportion 1', [
	cadre({ Size: px(900, 40) }, [o('UISizeConstraint', { MinSize: [0, 100], MaxSize: [440, 1e9] })]),
	cadre({ Size: px(240, 60) }, [o('UIAspectRatioConstraint', { AspectRatio: 3 })]),
], [[0, 0, 440, 100], [0, 0, 180, 60]])
await essai('UIScale agrandit le cadre et ce qu’il contient', [cadre({ Size: px(100, 50), Position: px(10, 10) }, [o('UIScale', { Scale: 2 }), cadre({ Size: px(10, 10), Position: px(5, 5) })])],
	[[10, 10, 200, 100], [20, 20, 20, 20]])
await essai('liste verticale centrée, rangée par LayoutOrder', [cadre({ Size: px(200, 300) }, [
	o('UIPadding', { PaddingTop: [0, 10], PaddingLeft: [0, 10], PaddingRight: [0, 10] }),
	o('UIListLayout', { SortOrder: 'LayoutOrder', HorizontalAlignment: 'Center', Padding: [0, 8] }),
	cadre({ Size: px(60, 30), LayoutOrder: 2 }), cadre({ Size: px(100, 40), LayoutOrder: 1 }),
])], [[0, 0, 200, 300], [0, 0, 100, 78], [70, 58, 60, 30], [50, 10, 100, 40]])
await essai('grille : trois colonnes, la dernière ligne n’est pas recentrée', [cadre({ Size: px(320, 200) }, [
	o('UIGridLayout', { CellSize: px(100, 50), HorizontalAlignment: 'Center' }), ...[1, 2, 3, 4].map(() => cadre()),
])], [[0, 0, 320, 200], [0, 0, 310, 105], [5, 0, 100, 50], [110, 0, 100, 50], [215, 0, 100, 50], [5, 55, 100, 50]])
// Les quatre suivants sont des mesures de Studio, publiées par r-interface (docs/layout.md)
const auto = { AutomaticSize: 'X' }, bords = o('UIPadding', { PaddingLeft: [0, 6], PaddingRight: [0, 6] })
await essai('automatique : la part relative se lit sur la taille stable', [cadre({ Size: px(30, 20), ...auto }, [cadre({ Size: px(20, 20), Position: [1, 5, 0, 0] })])],
	[[0, 0, 55, 20], [35, 0, 20, 20]])
await essai('automatique : un enfant de largeur 1 dans des marges', [cadre({ Size: px(20, 20), ...auto }, [bords, cadre({ Size: [1, 0, 1, 0] })])], [[0, 0, 32, 20], [6, 0, 20, 20]])
await essai('automatique : MinSize se compte dans les marges', [cadre({ Size: px(0, 20), ...auto }, [bords, o('UISizeConstraint', { MinSize: [22, 0] }), cadre({ Size: px(8, 8) })])],
	[[0, 0, 34, 20], [6, 0, 8, 8]])
await essai('automatique : un enfant dépasse MaxSize', [cadre({ Size: px(0, 20), ...auto }, [o('UISizeConstraint', { MaxSize: [30, 1e9] }), cadre({ Size: px(40, 8) })])],
	[[0, 0, 40, 20], [0, 0, 40, 8]])
await essai('page déroulée de 30 pixels', [o('ScrollingFrame', { Size: px(100, 100), CanvasSize: px(0, 0), AutomaticCanvasSize: 'Y', CanvasPosition: [0, 30] }, [
	o('UIListLayout'), cadre({ Size: [1, 0, 0, 80] }), cadre({ Size: [1, 0, 0, 80] }),
])], [[0, 0, 100, 100], [0, 0, 100, 160], [0, -30, 100, 80], [0, 50, 100, 80]])

// Texte. Studio : « Larry » en FredokaOne 100 mesure 225 px, et 16,83 dans un BillboardGui de 60 x 17.
const lignes = (Text, p) => page.evaluate(([a, W]) => {
	poser(a, W, 600)
	const n = tous.find((n) => n.texte), t = n.texte
	return { S: t.S * t.zoom, l: t.l, casse: t.casse, vues: t.vues, lignes: t.lignes.map((g) => n.lettres.slice(g.a, g.b).map((c) => c.g).join('')) }
}, [ecran([texte(Text, p)]), 800])
assert(Math.abs((await lignes('Larry', { Size: px(500, 200), TextSize: 100 })).l - 225) < 1, 'largeur de « Larry »')
const tete = await page.evaluate((a) => poser(a, 800, 600)[0].enfants[0].texte, { c: 'PlayerGui', n: '', e: [o('BillboardGui', { Size: px(60, 17) }, [texte('Larry', { Size: [1, 0, 1, 0], TextScaled: true })])] })
assert(Math.abs(tete.S * tete.zoom - 16.83) < 0.03, 'texte ajusté au-dessus d’une tête')
assert.deepEqual((await lignes('Lots et boutique', { Size: px(90, 60), TextSize: 20, TextWrapped: true })).lignes, ['Lots et ', 'boutique'], 'un mot passe à la ligne')
const etroit = await lignes('boutique', { Size: px(50, 25), TextSize: 20, TextWrapped: true })
assert(etroit.casse && etroit.lignes.length === 2 && etroit.vues === 1, 'mot trop long : coupé, et la deuxième ligne ne tient pas')
assert.equal((await lignes('Tir', { Size: px(300, 40), TextScaled: true })).S, 40, 'TextScaled prend toute la hauteur')
assert.deepEqual((await lignes('<b>Oui</b> &amp; <font color="#FF0000">non</font>', { RichText: true, Size: px(300, 40) })).lignes, ['Oui & non'])
assert.deepEqual((await lignes('<b>Oui', { RichText: true, Size: px(300, 40) })).lignes, ['<b>Oui'], 'balise mal fermée : Roblox montre la source')

// Dessin : la couleur de quelques points
const points = (enfants, p, ...xy) => page.evaluate(([a, xy]) => {
	const ctx = dessiner(a, { L: 800, H: 600, k: 1 }).getContext('2d')
	return xy.map(([x, y]) => [...ctx.getImageData(x, y, 1, 1).data].map((c) => c.toString(16).padStart(2, '0')).join(''))
}, [ecran(enfants, p), xy])
const fenetre = [cadre({ Size: px(200, 200), BackgroundColor3: '0000FF', BorderSizePixel: 0, ZIndex: 5 }, [cadre({ Size: px(50, 50), BackgroundColor3: 'FF0000', BorderSizePixel: 0 })])]
assert.deepEqual(await points(fenetre, { ZIndexBehavior: 'Global' }, [25, 83]), ['0000ffff'], 'Global : la fenêtre cache son contenu')
assert.deepEqual(await points(fenetre, { ZIndexBehavior: 'Sibling' }, [25, 83]), ['ff0000ff'], 'Sibling : le contenu est devant')
const rond = { Size: px(100, 100), Position: px(300, 0), BackgroundColor3: '00FF00', BorderSizePixel: 0 }
assert.deepEqual(await points([cadre(rond, [o('UICorner', { CornerRadius: [0.5, 0] }), o('UIStroke', { Thickness: 10, Color: 'FF00FF' })])], {}, [350, 108], [302, 60], [295, 108], [285, 108]),
	['00ff00ff', '00000000', 'ff00ffff', '00000000'], 'coins ronds et contour')
assert.deepEqual(await points([cadre({ ...rond, BackgroundColor3: 'FFFFFF' }, [o('UIGradient', { Color: [[0, '000000'], [1, 'FFFFFF']], Transparency: [[0, 0], [1, 0]] })])], {}, [350, 108]),
	['b5b5b5ff'], 'dégradé : Roblox mélange les carrés, le milieu du noir au blanc est clair')

// Défauts : un petit bouton sous le manche et à moitié sous un cadre, puis la même chose devant le manche, puis un écran du décor
const defauts = (arbre, L, H) => page.evaluate(([a, L, H]) => verifier(a, L, H).map((d) => d.genre).sort(), [arbre, L, H])
const serre = [
	o('TextButton', { ...POLICE, Text: 'Aller', TextSize: 12, Size: px(100, 40), Position: [0, 10, 1, -80] }), cadre({ Size: px(50, 40), Position: [0, 60, 1, -80] }),
]
const attendus = ['bouton de moins de 48 px', 'bouton sous le manche', 'recouvert en partie', 'texte de moins de 15 px']
assert.deepEqual(await defauts(ecran(serre), 667, 375), attendus)
assert.deepEqual(await defauts(ecran(serre, { DisplayOrder: 10 }), 667, 375), attendus.map((g) => g.replace('sous le', 'sur le')))
assert.deepEqual(await defauts(o('SurfaceGui', {}, [texte('Pain au chocolat ou chocolatine ?', { Size: px(200, 40), TextSize: 30, TextWrapped: true })]), 600, 300), ['texte coupé en bas'])
await navigateur.close()
console.log(`Écran : ${nombre} boîtes, 7 textes, 4 dessins et 3 recherches de défauts justes.`)
