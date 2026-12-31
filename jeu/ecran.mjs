// Montre l'écran d'un joueur (menus, boutons, bandeaux) comme Roblox le dessinerait, sans Roblox. Il faut node et Playwright.
//   node ecran.mjs <scène> surfaces              écrans du décor → sortie/surfaces_<scène>/K.png, que Blender colle sur les pièces
//   node ecran.mjs <scène> [image …] [telephone] interface posée sur les images de Blender → sortie/final_<scène>/NNN.jpg
//   node ecran.mjs <scène> verifier [image …] [LxH …]   les défauts : petits boutons, textes coupés (écrans du décor compris), recouvrements…
//   node ecran.mjs <scène> video                 → ../apercus/<scène>.mp4, ou .jpg pour une photo
//   node ecran.mjs mesurer                       pour filmer.luau : un arbre par ligne, les tailles des objets en réponse
// « telephone » dessine aussi le manche et le bouton de saut de Roblox. La mise en page et le dessin sont dans ecran_dessin.js.
import { spawnSync } from 'node:child_process'
import fs from 'node:fs'
import { createRequire } from 'node:module'
import readline from 'node:readline'
import { fileURLToPath } from 'node:url'

const ICI = fileURLToPath(new URL('.', import.meta.url))
const { chromium } = createRequire(import.meta.url)('playwright')
const TAILLES = ['667x375', '844x390', '1024x768', '1280x720', '1920x1080']
const POIDS_MAX = 4e6 // octets, pour que la vidéo s'ouvre vite sur GitHub

// Roblox règle la taille d'une police sur la hauteur de ligne écrite dans le fichier (table « hhea »).
function lirePolice(famille, graisse, fichier) {
	const d = fs.readFileSync(`${ICI}../blender/polices/${fichier}`), tables = {}
	for (let i = 0; i < d.readUInt16BE(4); i++) tables[d.toString('latin1', 12 + 16 * i, 16 + 16 * i)] = d.readUInt32BE(20 + 16 * i)
	const unites = d.readUInt16BE(tables.head + 18)
	const [haut, bas, jour] = [4, 6, 8].map((o) => d.readInt16BE(tables.hhea + o) / unites)
	return { famille, graisse, donnees: d.toString('base64'), nom: `${famille}-${graisse}`, haut, ratio: haut - bas + jour }
}
export async function ouvrir() {
	const navigateur = await chromium.launch(), page = await navigateur.newPage()
	page.on('pageerror', (e) => { throw e })
	await page.addScriptTag({ path: ICI + 'ecran_dessin.js' })
	const table = JSON.parse(fs.readFileSync(ICI + '../blender/polices/polices.json', 'utf8'))
	table.RobotoCondensed = { 700: '../../jeu/polices/RobotoCondensed-700.ttf' } // celle de l'interface : le décor ne s'en sert pas
	const polices = Object.entries(table).flatMap(([f, g]) => Object.entries(g).map(([graisse, fichier]) => lirePolice(f, graisse, fichier)))
	await page.evaluate(async (polices) => {
		for (const { famille, graisse, donnees, ...police } of polices) {
			document.fonts.add(await new FontFace(police.nom, `url(data:font/ttf;base64,${donnees})`).load())
			;(POLICES[famille] ??= {})[graisse] = police
		}
	}, polices)
	return { navigateur, page }
}
// Les images que le jeu a faites lui-même (carrées) : filmer.luau a gardé leurs pixels
async function chargerImages(page, film) {
	for (let i = 1; i <= (film.imagesDuJeu ?? 0); i++) {
		await page.evaluate(async ([uri, base64]) => {
			const pixels = new Uint8ClampedArray(await (await fetch('data:;base64,' + base64)).arrayBuffer()), cote = Math.sqrt(pixels.length / 4)
			IMAGES[uri] = new OffscreenCanvas(cote, cote)
			IMAGES[uri].getContext('2d').putImageData(new ImageData(pixels, cote), 0, 0)
		}, [`opaque://${i}`, fs.readFileSync(`sortie/image_${i}.rgba`, 'base64')])
	}
}
const png = (donnees) => Buffer.from(donnees.split(',')[1], 'base64')
const numero = (i) => String(i).padStart(3, '0')

async function surfaces(page, nom, film) {
	fs.mkdirSync(`sortie/surfaces_${nom}`, { recursive: true })
	const ecrans = Object.values(film.surfacesArbres) // une liste vide arrive de Lune comme un objet vide
	for (const { id, largeurPx: L, hauteurPx: H, arbre } of ecrans) {
		const k = Math.min(4, 2048 / Math.max(L, H)) // net de près, sans texture géante
		fs.writeFileSync(`sortie/surfaces_${nom}/${id}.png`, png(await page.evaluate(([a, L, H, k]) => dessinerSurface(a, L, H, k).toDataURL(), [arbre, L, H, k])))
	}
	console.log(`${ecrans.length} écran(s) du décor → jeu/sortie/surfaces_${nom}/`)
}

async function images(page, nom, film, numeros, telephone) {
	fs.mkdirSync(`sortie/final_${nom}`, { recursive: true })
	for (let i = 1; fs.existsSync(`sortie/vues_${nom}/${numero(i)}.png`); i++) { // les scènes 3D de l'interface
		await page.evaluate(async ([i, vue]) => { VUES[i] = await createImageBitmap(await (await fetch(vue)).blob()) },
			[i, 'data:image/png;base64,' + fs.readFileSync(`sortie/vues_${nom}/${numero(i)}.png`, 'base64')])
	}
	let sansFond = 0
	for (const i of numeros) {
		const fichier = `sortie/film_${nom}/${numero(i)}.png`, fond = fs.existsSync(fichier) && 'data:image/png;base64,' + fs.readFileSync(fichier, 'base64')
		if (!fond) sansFond++
		const arbre = film.ecrans[film.ecranParImage[i - 1]]
		const o = { L: film.largeur, H: film.hauteur, camera: film.cameras[i - 1], telephone }
		const jpg = await page.evaluate(async ([arbre, o, fond]) => {
			const image = fond && (await createImageBitmap(await (await fetch(fond)).blob()))
			o.k = Math.max(image ? image.width / o.L : 1, arbre && o.L < 1000 ? 2 : 1) // un écran de téléphone est dessiné en double : ses textes restent nets
			const toile = Object.assign(document.createElement('canvas'), { width: Math.round(o.L * o.k), height: Math.round(o.H * o.k) })
			const ctx = toile.getContext('2d')
			const nuit = ctx.createLinearGradient(0, 0, 0, toile.height)
			nuit.addColorStop(0, '#0B0A2A')
			nuit.addColorStop(1, '#5A2A66')
			ctx.fillStyle = nuit
			ctx.fillRect(0, 0, toile.width, toile.height)
			if (image) ctx.drawImage(image, 0, 0, toile.width, toile.height)
			if (arbre) ctx.drawImage(dessiner(arbre, o), 0, 0)
			return toile.toDataURL('image/jpeg', 0.92)
		}, [arbre, o, fond])
		fs.writeFileSync(`sortie/final_${nom}/${numero(i)}.jpg`, png(jpg))
	}
	console.log(`images → jeu/sortie/final_${nom}/${sansFond ? ` (${sansFond} sans image de Blender : fond uni)` : ''}`)
}

// shortcut: la scène est jouée à une seule taille d'écran, à refaire à l'autre taille si un script change ses menus selon l'écran
async function verifier(page, film, numeros, tailles) {
	const genres = {} // genre → objet → détail → tailles d'écran
	const chercher = async (arbre, L, H, t) => {
		for (const d of await page.evaluate(([a, L, H]) => verifier(a, L, H), [arbre, L, H])) {
			(((genres[d.genre] ??= {})[d.objet] ??= {})[d.detail] ??= new Set()).add(t)
		}
	}
	const vus = new Set(numeros.map((i) => film.ecranParImage[i - 1]).filter((e) => e !== undefined)), decor = Object.values(film.surfacesArbres)
	for (const t of tailles) for (const e of vus) await chercher(film.ecrans[e], ...t.split('x').map(Number), t)
	for (const s of decor) await chercher(s.arbre, s.largeurPx, s.hauteurPx, 'écran du décor')
	for (const [genre, objets] of Object.entries(genres).sort()) {
		console.log(`\n${genre}`)
		const pareils = {} // les objets qui ont exactement le même défaut tiennent sur une ligne
		for (const [objet, details] of Object.entries(objets)) {
			const suite = Object.entries(details).map(([d, t]) => `${d} [${tailles.every((x) => t.has(x)) ? 'partout' : [...t].join(' ')}]`.trim())
			;(pareils[suite.join(' ; ')] ??= []).push(objet)
		}
		for (const [suite, noms] of Object.entries(pareils)) console.log(`  ${suite} : ${noms.join(', ')}`)
	}
	const nb = Object.values(genres).reduce((n, o) => n + Object.keys(o).length, 0)
	console.log(`\n${vus.size} interface(s) et ${decor.length} écran(s) du décor regardés : ${nb ? `${nb} défaut(s)` : 'aucun défaut trouvé'}`)
	process.exitCode = nb ? 1 : 0
}

function video(nom, film) {
	const dossier = `sortie/final_${nom}`
	const manque = film.cameras.findIndex((_, i) => !fs.existsSync(`${dossier}/${numero(i + 1)}.jpg`))
	if (manque >= 0) throw new Error(`image ${manque + 1} absente : lance d'abord « node ecran.mjs ${nom} »`)
	if (film.images === 1 || film.ips <= 1) { // des photos, pas un mouvement
		film.cameras.forEach((_, i) => fs.copyFileSync(`${dossier}/${numero(i + 1)}.jpg`, `../apercus/${nom}${film.images > 1 ? `_${i + 1}` : ''}.jpg`))
		return console.log(`${film.images} photo(s) → apercus/${nom}*.jpg`)
	}
	const sortie = `../apercus/${nom}.mp4`
	for (const qualite of [21, 24, 27, 30, 33, 36]) { // on ne perd en finesse que si la vidéo est trop lourde
		const entree = ['-y', '-v', 'error', '-framerate', film.ips, '-i', `${dossier}/%03d.jpg`, '-frames:v', film.images, '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2']
		const r = spawnSync('ffmpeg', [...entree, '-c:v', 'libx264', '-preset', 'slow', '-crf', qualite, '-pix_fmt', 'yuv420p', '-movflags', '+faststart', sortie].map(String), { stdio: 'inherit' })
		if (r.status) process.exit(1)
		const poids = fs.statSync(sortie).size
		if (poids < POIDS_MAX) return console.log(`apercus/${nom}.mp4 : ${(poids / 1e6).toFixed(1)} Mo, ${film.images} images`)
	}
	throw new Error(`apercus/${nom}.mp4 dépasse 4 Mo : raccourcis la scène`)
}

async function principal([nom, ...reste]) {
	process.chdir(ICI)
	if (!nom) return console.log(fs.readFileSync('ecran.mjs', 'utf8').split('\nimport')[0].replaceAll('// ', '').replaceAll('//', ''))
	const film = nom !== 'mesurer' && JSON.parse(fs.readFileSync(`sortie/film_${nom}.json`, 'utf8'))
	if (reste[0] === 'video') return video(nom, film)
	const { navigateur, page } = await ouvrir()
	if (film) await chargerImages(page, film)
	if (nom === 'mesurer') {
		for await (const ligne of readline.createInterface({ input: process.stdin })) {
			if (ligne === 'fin') break
			process.stdout.write(JSON.stringify(await page.evaluate((q) => mesures(q.arbre, q.largeur, q.hauteur), JSON.parse(ligne))) + '\n')
		}
	} else if (reste[0] === 'surfaces') await surfaces(page, nom, film)
	else {
		const choix = reste.filter((a) => /^\d+$/.test(a)).map(Number), tailles = reste.filter((a) => /^\d+x\d+$/.test(a))
		for (const i of choix) if (!film.cameras[i - 1]) throw new Error(`image ${i} inconnue : le film va de 1 à ${film.images}`)
		const numeros = choix.length ? choix : film.cameras.map((_, i) => i + 1)
		if (reste[0] === 'verifier') await verifier(page, film, numeros, tailles.length ? tailles : TAILLES)
		else await images(page, nom, film, numeros, reste.includes('telephone'))
	}
	for (const a of await page.evaluate(() => [...avertis])) console.error('Attention : ' + a)
	await navigateur.close()
}
if (process.argv[1] === fileURLToPath(import.meta.url)) await principal(process.argv.slice(2))
