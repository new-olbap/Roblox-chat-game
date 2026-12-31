// node planches.mjs : refait les trois planches d'autocollants (normal, appuye, desactive), en PNG ici et en pixels compressés dans ../src/planches.
// Les dessins : base.js, a.js, b.js, c.js (ICONES.nom = [papier, dessin], dans un carré de 64). Leur ordre : liste.json. Leurs couleurs : dessin.css.
import { createRequire } from 'module'
import { readFileSync, readdirSync, unlinkSync, writeFileSync } from 'fs'
import { constants, crc32, deflateSync, zstdCompressSync } from 'zlib'
const { chromium } = createRequire(import.meta.url)('playwright')
const ICI = import.meta.dirname + '/', MODULES = ICI + '../src/planches/'
const COTE = 1008, CASE = 112, PAR_LIGNE = 9, MARGE = 12 // une case montre de -12 à 76 dans le carré du dessin
const PAPIER = { normal: [255, 255, 255], appuye: [11, 18, 56], desactive: [221, 222, 227] } // désactivé : le blanc à 86 % sur l'encre

// 1. Les cases : 72 dessins, chacun penché à sa façon (et son mot dans l'autre sens), puis deux pièces sur la dernière ligne.
const ICONES = {}, lire = lot => new Function('ICONES', readFileSync(`${ICI}${lot}.js`, 'utf8'))(ICONES)
lire('base')
const REFERENCE = { piece: [-8, -3], ticket: [7, -3], boutique: [-6, 3], recompenses: [5, -3], pseudo: [4, -4], reglages: [-7, 2], autre: [-6, -2], descendre: [5, 2] }
const noms = [...Object.keys(ICONES), ...Object.values(JSON.parse(readFileSync(ICI + 'liste.json', 'utf8'))).flatMap(Object.keys)]
for (const lot of ['a', 'b', 'c']) lire(lot)
const cases = noms.map((nom, i) => {
	const sens = i % 2 ? 1 : -1
	const [penche, mot] = REFERENCE[nom] ?? [sens * (3 + i * 3 % 5), -sens * (2 + i % 3)]
	return { nom, penche, mot, x: i % PAR_LIGNE * CASE, y: Math.floor(i / PAR_LIGNE) * CASE }
})
const absents = noms.filter(n => !ICONES[n])

const chemin = (classe, d) => `<path class="${classe}" d="${d}"/>`
function dessiner({ nom, penche, x, y }, etat) {
	if (!ICONES[nom]) return ''
	const [papier, dessin] = ICONES[nom], eteint = etat === 'desactive'
	return `<g transform="translate(${x} ${y}) scale(${CASE / (64 + 2 * MARGE)}) translate(${MARGE} ${MARGE}) rotate(${etat === 'appuye' ? 0 : penche} 32 32)">` +
		(eteint ? chemin('ombre', papier) : '') + chemin('papier', papier) + (eteint ? chemin('pointille', papier) : '') + dessin + '</g>'
}

// L'étiquette de la question, son coin décollé et son ombre : 3 cases. Le même tracé que la référence (388 x 112), ramené à 324 x 94.
function etiquette(etat) {
	if (etat !== 'normal') return ''
	const l = 388, h = 112, x = 60, y = 50
	const bord = `M-4 ${h * .06}L${l * .58} ${h * -.01}L${l + 5} ${h * -.05}L${l - 3} ${h + 2}L${l * .4} ${h + 1}`
	return `<g transform="translate(0 896) scale(${336 / 405} ${CASE / 126}) translate(6 7)">` + chemin('ombre', `${bord}L2 ${h - 2}Z`) + chemin('papier', `${bord}L${x} ${h}L0 ${h - y}Z`) +
		chemin('nuance', `M0 ${h - y}L${x} ${h}L${x * .92} ${h - y * 1.12}Z`) + chemin('aplat', `M0 ${h - y}L${x} ${h}L${x * .68} ${h - y * 1.12}Z`) +
		chemin('nuance', `M0 ${h - y}L${x} ${h}L${x * .9} ${h - y * .35}L${x * .24} ${h - y * 1.04}Z`) + '</g>'
}

// La bande du mot : papier coupé de travers, jaune au milieu. 2 cases, étirée en neuf morceaux dans le jeu (24 pixels de bord).
// Les tirets du haut et du bas sont plus courts : le jeu les étire avec la bande, deux à trois fois.
const tirets = (pas, d) => `<path class="pointille" style="stroke-width:3.5;stroke-dasharray:${pas};transform:none" d="${d}"/>`
function bande(etat) {
	const papier = 'M2 7.4L219.8 2L222 105.700L4.200 110Z'
	return `<g transform="translate(336 896)">` + (etat === 'desactive' ? chemin('ombre', papier) : '') + chemin('papier', papier) +
		(etat === 'normal' ? chemin('aplat', 'M14.500 14.500H209.500V97.500H14.500Z') : '') +
		(etat === 'desactive' ? tirets('4.5 2.8', 'M12.500 12.500H211.500M211.500 99.500H12.500') + tirets('11.5 7', 'M211.500 12.500V99.500M12.500 99.500V12.500') : '') + '</g>'
}

// 2. Les pixels, peints par Chromium. Sous la partie transparente, la couleur du bord : sinon un liseré sombre apparaît quand l'image est réduite.
const nav = await chromium.launch(), page = await nav.newPage()
async function peindre(etat) {
	const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${COTE}" height="${COTE}"><style>${readFileSync(ICI + 'dessin.css', 'utf8')}</style><g class="auto ${etat}">` +
		cases.map(c => dessiner(c, etat)).join('') + etiquette(etat) + bande(etat) + '</g></svg>'
	const base64 = await page.evaluate(async ([svg, cote]) => {
		const image = new Image()
		image.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg)
		await image.decode()
		const toile = Object.assign(document.createElement('canvas'), { width: cote, height: cote }), c = toile.getContext('2d')
		c.drawImage(image, 0, 0)
		const lu = new FileReader()
		return new Promise(fini => { lu.onload = () => fini(lu.result.split(',')[1]); lu.readAsDataURL(new Blob([c.getImageData(0, 0, cote, cote).data])) })
	}, [svg, COTE])
	const p = Buffer.from(base64, 'base64'), papier = PAPIER[etat]
	const inconnus = new Set()
	for (let i = 0; i < p.length; i += 4) {
		const x = i / 4 % COTE, y = Math.floor(i / 4 / COTE), dansEtiquette = y >= 896 && x < 336
		if (dansEtiquette && p[i + 3] < 32) inconnus.add(i)
		if (!dansEtiquette && p[i + 3] < 255 || p[i + 3] < 32) papier.forEach((v, k) => { p[i + k] = v })
	}
	for (let tour = 0; tour < 8; tour++) { // l'étiquette a deux bords, le papier et son ombre : chaque pixel transparent prend la couleur de son voisin
		const trouves = []
		for (const i of inconnus) {
			const v = [i - 4, i + 4, i - 4 * COTE, i + 4 * COTE].find(j => j < p.length && !inconnus.has(j))
			if (v !== undefined) trouves.push([i, v])
		}
		for (const [i, v] of trouves) { inconnus.delete(i); p.copy(p, i, v, v + 3) }
	}
	return p
}

// 3. Rien ne touche le bord d'une case : sinon un morceau du voisin apparaîtrait à côté du dessin.
const plein = (p, x, y) => p[(y * COTE + x) * 4 + 3] > 0
function controler(p, etat) {
	for (const { nom, x, y } of cases) {
		let dedans = 0
		for (let k = 0; k < CASE; k++) {
			if (plein(p, x + k, y) || plein(p, x + k, y + CASE - 1) || plein(p, x, y + k) || plein(p, x + CASE - 1, y + k)) throw Error(`${nom} (${etat}) touche le bord de sa case`)
			dedans += plein(p, x + k, y + CASE / 2)
		}
		if (!dedans && !absents.includes(nom)) throw Error(`${nom} (${etat}) : case vide`)
	}
}

function png(p) {
	const bloc = (type, corps) => {
		const b = Buffer.concat([Buffer.alloc(4), Buffer.from(type), corps, Buffer.alloc(4)])
		b.writeUInt32BE(corps.length)
		b.writeUInt32BE(crc32(b.subarray(4, -4)), b.length - 4)
		return b
	}
	const entete = Buffer.from([0, 0, COTE >> 8, COTE & 255, 0, 0, COTE >> 8, COTE & 255, 8, 6, 0, 0, 0])
	const lignes = Buffer.concat(Array.from({ length: COTE }, (_, y) => [Buffer.alloc(1), p.subarray(y * COTE * 4, (y + 1) * COTE * 4)]).flat())
	return Buffer.concat([Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'), bloc('IHDR', entete), bloc('IDAT', deflateSync(lignes, { level: 9 })), bloc('IEND', Buffer.alloc(0))])
}

for (const f of readdirSync(MODULES)) unlinkSync(MODULES + f)
for (const etat of Object.keys(PAPIER)) {
	const p = await peindre(etat)
	controler(p, etat)
	writeFileSync(`${ICI}${etat}.png`, png(p))
	const z = zstdCompressSync(p, { params: { [constants.ZSTD_c_compressionLevel]: 22 } })
	if (!(z[4] >> 6) && !(z[4] & 32)) throw Error('la taille des pixels manque : Roblox refuserait de les décompresser')
	const texte = z.toString('base64'), morceaux = texte.match(/.{1,180000}/g) // un script Roblox s'arrête à 200 000 caractères
	morceaux.forEach((m, i) => writeFileSync(`${MODULES}${etat}${i + 1}.luau`, `-- Généré par icones/planches.mjs\nreturn "${m}"\n`))
	console.log(etat, z.length, 'octets,', morceaux.length, 'module(s)')
}
await nav.close()
writeFileSync(MODULES + 'cases.luau', '-- Généré par icones/planches.mjs : pour chaque dessin, sa case, sa penchée dans l\'image et celle de son mot.\nreturn {\n' +
	cases.map((c, i) => `\t${c.nom} = { ${i}, ${c.penche}, ${c.mot} },\n`).join('') + '}\n')
console.log(noms.length, 'dessins', absents.length ? 'dont pas encore dessinés : ' + absents.join(', ') : '')
