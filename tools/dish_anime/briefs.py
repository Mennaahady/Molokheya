#!/usr/bin/env python3
"""One hand-written visual brief per dish, keyed by seed id.

An ingredient list cannot express FORM, and form is what makes a dish
recognisable. "flour, yeast, sugar, oil, lemon" is zalabya - fried dough
balls drenched in syrup - and assembly from that list draws flour. Molokheya
is jute leaves, garlic, coriander and chicken, and nothing in the list says
"smooth dark green soup with the chicken served separately".

So every brief names, in this order:

  1. FORM - the shape the dish takes, stated first and plainly
  2. THE SIGNATURE - the one thing it is recognised by, said emphatically
  3. NEGATIVES - what it must not be, when there is a plausible wrong answer
  4. PROPS - one or two real accompaniments, never an invented garnish

Props are culinary reality, not the seed: the seed records what you cook
with, not what reaches the table, so bread, a lemon wedge and pickles are
fair. The test is whether an Egyptian cook would put it there.

Staging, style and the "no text, no hands" clause are appended by
generate.py - none of that belongs in a brief here.
"""

BRIEFS = {

# ----------------------------------------------------------------- breakfast

"ful_medames":
    "Egyptian ful medames served as a thick dip, not a soup: a shallow wide "
    "dish of SPLIT DRIED FAVA BEANS, brown-skinned and oval, NOT white "
    "cannellini and NOT chickpeas, coarsely mashed into a dense spreadable "
    "paste with some beans left whole, the surface spread flat and dimpled "
    "into a shallow well holding a pool of olive oil. Thick enough to hold "
    "the dimple, NO broth and nothing to ladle. Scattered with chopped "
    "parsley, diced red tomato and cumin. NO fried onions - that belongs on "
    "koshari. Torn baladi bread and a lemon wedge beside it.",

"taameya":
    "Egyptian ta'meya, the fava bean falafel: thick domed rounds closer to a "
    "puck than a flat disc, craggy fried crust in deep golden brown and never "
    "near-black, coated in sesame seeds. Two broken open showing a soft airy "
    "VIVID BRIGHT GREEN interior flecked with parsley, dill and coriander. It "
    "is fava bean ta'meya, NOT chickpea falafel - the inside must be bright "
    "green, never beige. A small bowl of tahini and sliced tomato alongside.",

"taameya_bil_furn":
    "Oven-baked Egyptian ta'meya: the same fava bean patties as fried ta'meya "
    "but BAKED, so the crust is matte, evenly golden and dry rather than "
    "craggy and glistening, and the domes are slightly flatter where they sat "
    "on the tray. Sesame seeds on top, lightly toasted. One split open "
    "showing the BRIGHT GREEN herb interior - fava, never chickpea, never "
    "beige inside. Arranged on a baking tray liner. A bowl of tahini beside.",

"shakshuka":
    "Egyptian shakshuka: WHOLE EGGS cracked into and poached on top of a "
    "chunky red tomato, onion and green pepper sauce in a shallow pan, the "
    "yolks left intact, domed and glossy orange, the whites just set and "
    "still soft. The eggs must sit ON the sauce as distinct rounds, NOT "
    "stirred through it and NOT scrambled. Scattered with chopped parsley. "
    "Torn baladi bread for scooping.",

"beid_bel_basturma":
    "Egyptian eggs with basturma: fried eggs cooked on a layer of thin round "
    "slices of BASTURMA, dark red cured beef edged with a rust-brown crust of "
    "fenugreek paste, the slices curling at the edges from the heat. The "
    "yolks stay whole and runny. The basturma must read as thin dark-red "
    "cured slices, NOT as bacon and NOT as minced meat. Served in the pan, "
    "black pepper over the top, baladi bread beside.",

"omelette_masri":
    "Egyptian vegetable omelette: a thick folded omelette, pale gold and "
    "softly set, packed with visible diced onion, tomato and green pepper and "
    "flecked with parsley so the vegetables show through the egg rather than "
    "sitting on top. Folded once and slightly split along the fold to reveal "
    "the filling. NOT a flat crepe and NOT scrambled. Baladi bread alongside.",

"eggah_khodar":
    "Egyptian eggah: a THICK BAKED EGG CAKE, far denser than an omelette, "
    "more vegetable than egg, cut into a wedge so the cross-section shows "
    "grated zucchini and carrot and chopped onion suspended all the way "
    "through a firm set egg batter, flecked with parsley. The top is browned "
    "and slightly domed. It is a sliceable cake, NOT a folded omelette and "
    "NOT a frittata with a runny centre. One wedge lifted out on a plate.",

"beid_maslou_bel_dukkah":
    "Egyptian boiled eggs with dukkah: hard-boiled eggs peeled and HALVED "
    "LENGTHWAYS, laid cut-side up so the firm pale yolks show, generously "
    "dipped and dusted along the cut face with dukkah - a coarse dry crumble "
    "of crushed nuts, toasted sesame, cumin and coriander, visibly granular "
    "and never a smooth paste or sauce. A small mound of the loose dukkah "
    "beside them for dipping, and a little dish of olive oil.",

"fiteer_meshaltet":
    "Egyptian fiteer meshaltet: a round layered pastry of MANY PAPER-THIN "
    "LEAVES of dough brushed with ghee and baked until the top is blistered "
    "in irregular golden and deep-brown patches, the edges ruffled and "
    "crisp. Cut into a wedge and lifted slightly so the cross-section shows "
    "dozens of separate flaky layers, NOT a solid bread and NOT a pizza "
    "base. A small pot of honey beside it.",

"balila":
    "Egyptian balila: WHOLE WHEAT BERRIES, plump and pearly, swollen and "
    "distinctly separate, served in a bowl of warm sweet milk that half "
    "covers them so the grains mound above the surface. Topped with raisins, "
    "chopped nuts and a dusting of cinnamon. The grains must stay individual "
    "and visible, NOT dissolved into a smooth porridge. A spoon in the bowl.",

"freekeh_bel_laban":
    "Egyptian freekeh milk porridge: cracked GREEN-BROWN freekeh grains, "
    "smoky and distinctly greenish against the white, suspended in warm "
    "sweetened milk in a bowl, the grains separate rather than dissolved. "
    "Topped with raisins, a cinnamon stick and chopped nuts. The green-brown "
    "of the freekeh against the pale milk is what the dish reads on.",

"gebna_tomatem":
    "Egyptian white cheese and tomato plate: thick slabs of crumbly white "
    "brined cheese, chalk-white and matte with a slightly rough broken edge, "
    "NOT a smooth yellow cheese and NOT melted, laid beside thick rounds of "
    "ripe red tomato and a scatter of black and green olives, the whole "
    "drizzled with olive oil. Torn baladi bread on the plate.",

"ful_akhdar_bel_salata":
    "Egyptian ful akhdar with salad: cooked fava beans, brown-skinned and "
    "holding their shape, served loose rather than mashed, tossed through a "
    "fresh chopped salad of diced tomato, cucumber and parsley with lemon and "
    "garlic, everything glossy with olive oil. The beans and the salad must "
    "read as separate ingredients mixed together, NOT as a mashed dip. Lemon "
    "half on the side.",

"ful_bil_lahma_mafrouma":
    "Egyptian ful with ground beef: mashed brown fava beans as a base with a "
    "generous spoonful of dark spiced MINCED BEEF piled in the centre, the "
    "mince visibly browned and crumbly and sitting ON the beans rather than "
    "stirred through. Diced tomato and chopped parsley around the edge, olive "
    "oil pooling. Torn baladi bread beside.",

"homos_sham":
    "Egyptian homos sham: WHOLE CHICKPEAS, pale gold and plump and holding "
    "their shape, served warm and loose in a bowl in a little of their own "
    "cooking liquid, dressed with lemon, garlic and cumin and dusted with "
    "more cumin on top. It is whole chickpeas in broth, NOT hummus and NOT a "
    "puree of any kind. A lemon wedge and chopped parsley.",

# ------------------------------------------------------------------ mainDish

"koshari":
    "Egyptian koshari served in a DEEP ROUND BOWL, not heaped on a flat "
    "plate, showing DISTINCT LAYERS: white rice and small dark BROWN lentils "
    "at the base (brown lentils, not green peas), a layer of ivory elbow "
    "macaroni, pale gold whole chickpeas, part-covered by a glossy brick-red "
    "tomato sauce LADLED OVER the top so it runs down between the layers, "
    "never sitting as a flat pool. Topped with a generous heaped pile of deep "
    "amber, tightly-curled crispy fried onions - the fried onion is the "
    "dish's signature and must be clearly visible, crisp and separate, never "
    "soft or stirred in. The bowl is SOLID OPAQUE WHITE CERAMIC and cannot be "
    "seen through - no glass, no transparency, nothing visible through its "
    "side. The layers are seen from ABOVE, in the ring of food left uncovered "
    "around the edge of the sauce.",

"molokhia_chicken":
    "Egyptian molokheya: a bowl of SMOOTH, THICK, DEEP DARK GREEN soup of "
    "finely chopped jute mallow leaves, uniformly green and slightly viscous, "
    "almost velvety, like a thick puree. NOT a chunky vegetable stew, NOT a "
    "clear broth, no visible vegetable chunks. Fried garlic and ground "
    "coriander on the surface as small dark flecks. Beside it a small bowl of "
    "plain white rice and pieces of boiled chicken on their own plate, never "
    "mixed into the green.",

"molokhia_bil_zeit":
    "Alexandrian oil molokheya: the same SMOOTH DEEP DARK GREEN jute mallow "
    "puree, thick and velvety and uniformly green with no vegetable chunks, "
    "but served plain with no meat at all - dressed instead with a visible "
    "slick of olive oil pooling on the surface and a heavy scatter of golden "
    "FRIED GARLIC. Baladi bread beside it, a lemon wedge. No chicken, no rice "
    "bowl.",

"hawawshi":
    "Egyptian hawawshi: spiced minced beef with onion, green pepper and "
    "parsley baked INSIDE a round baladi bread loaf, so it is a STUFFED "
    "BREAD, not meat on a plate. The bread is crisp and blistered with dark "
    "charred patches. Cut into four separated wedges so the cross-section "
    "shows the dark layer of mince pressed between two layers of bread. The "
    "meat is inside the bread, never loose alongside it. Pickles and a green "
    "chilli on the side.",

"mahshi_wara2_enab":
    "Egyptian mahshi wara2 enab: MANY VERY THIN, TIGHTLY ROLLED dark green "
    "vine leaf cigars, each no thicker than a finger, packed side by side in "
    "neat rows filling a wide shallow dish, glossy with olive oil and lemon. "
    "Thin and tightly wound, NOT fat loose parcels and NOT swimming in sauce. "
    "Lemon slices tucked between them.",

"mahshi_kromb":
    "Egyptian mahshi kromb: MANY SMALL TIGHT ROLLS of pale green cabbage "
    "leaf, each about the size of a finger, wrapped around a rice and minced "
    "beef filling and packed closely in rows filling a wide shallow pot, "
    "dozens of them, glossy from the light tomato broth. Many small "
    "individual rolls, NOT one large leaf draped over a pile of filling.",

"bamia_lahma":
    "Egyptian bamia: many SMALL whole okra pods with stem ends trimmed to a "
    "neat cone, each like a little green torpedo, staying distinctly GREEN "
    "and glossy, half-submerged in a loose brothy orange-red tomato and "
    "garlic sauce with tender braised beef chunks. The green pods against the "
    "red sauce is the contrast the dish reads on, so the pods stay whole and "
    "firm, never mushy. Chopped coriander over the top.",

"bamia_bil_zeit":
    "Egyptian bamia bil zeit, the meatless version: many SMALL whole okra "
    "pods, stem ends trimmed to a neat cone, staying distinctly GREEN and "
    "firm and glossy, half-submerged in a loose bright orange-red tomato and "
    "garlic sauce in a wide shallow pot. NO meat at all. The sauce stays thin "
    "and bright rather than thick and dark, so the green pods read against "
    "it. Chopped fresh coriander scattered over.",

"fattah":
    "Egyptian fattah: white rice with crisp toasted baladi bread shards "
    "around the edge, a red garlic-and-vinegar tomato sauce poured over the "
    "centre, and glossy braised beef chunks on top, scattered with fried "
    "garlic and parsley. The bread shards stay visibly crisp and separate, "
    "never soggy.",

"kofta_meshwiya":
    "Egyptian grilled kofta: long fingers of spiced minced beef and lamb "
    "moulded onto flat metal skewers, char-grilled with dark sear marks, laid "
    "in a row over a bed of white rice, with one skewer of grilled onion and "
    "green pepper. Chopped parsley-and-onion salad, a lemon wedge and baladi "
    "bread alongside.",

"kofta_bel_sos":
    "Egyptian kofta in tomato sauce: thick FINGERS of spiced minced beef, "
    "browned on the outside and holding their shape as distinct oblong "
    "pieces, lying half-submerged in a thick brick-red tomato sauce in a "
    "shallow pot. They are moulded fingers, NOT round meatballs and NOT loose "
    "mince. Chopped parsley over the top, white rice in a bowl beside.",

"kofta_sinia":
    "Egyptian kofta sinia: fingers of spiced minced beef laid in rows in a "
    "metal oven TRAY, packed between and under thick rounds of potato and "
    "slices of tomato, everything baked together so the surfaces are browned "
    "and the tray edges are dark and caramelised. It is a baked tray dish, "
    "NOT skewers and NOT kofta in a pot of sauce. Chopped parsley over the "
    "top, the tray shown from above.",

"dawood_basha":
    "Egyptian dawood basha: ROUND MEATBALLS, distinctly spherical and evenly "
    "browned, sitting in a thick brick-red tomato and onion sauce in a "
    "shallow dish, scattered with toasted PINE NUTS. They are round balls, "
    "NOT kofta fingers and NOT loose mince. Small whole onions cooked down in "
    "the sauce beside them. Chopped parsley, white rice in a bowl alongside.",

"kebda_eskandarani":
    "Alexandrian liver: thin STRIPS of beef liver, deep brown-purple and "
    "glossy, fried hard and fast with lots of sliced green pepper, garlic and "
    "chilli, tumbled together in a pan so the strips and peppers are mixed "
    "through each other. The liver reads as dark strips, NOT as a whole slab "
    "and NOT as mince. Baladi bread and a lemon wedge alongside.",

"torly":
    "Egyptian torly: a baked vegetable casserole in an oven dish where the "
    "vegetables stay as LARGE DISTINCT PIECES - thick rounds of dark-skinned "
    "eggplant, chunks of zucchini, potato and carrot and whole green beans - "
    "sitting in a reduced tomato sauce with pieces of beef between them. Each "
    "vegetable must stay identifiable by its own shape and colour, NOT cooked "
    "down into a uniform stew. The surface is browned from the oven.",

"hamam_mahshi":
    "Egyptian hamam mahshi: a WHOLE SMALL PIGEON, roasted to a deep glossy "
    "mahogany brown, plump and trussed, sitting whole on the plate with its "
    "cavity stuffed full of green-brown freekeh that spills slightly from the "
    "opening. It is one small whole bird, NOT a chicken and NOT jointed "
    "pieces. A mound of extra freekeh beside it and a lemon wedge.",

"ferakh_mashwiya":
    "Egyptian grilled chicken: a spatchcocked half chicken, skin deeply "
    "charred in patches and glossy with a red-gold marinade, the grill bars "
    "having left dark stripes across it, on a plate with a lemon wedge and "
    "baladi bread. The skin must read as charred and crisp rather than pale "
    "and roasted.",

"ferakh_bel_furn":
    "Egyptian oven-roasted chicken and potatoes: pieces of bone-in chicken "
    "with browned crisp skin sitting in an oven tray among thick wedges of "
    "potato that have caught colour at their edges, everything glossy with "
    "the pan juices and flecked with garlic and cumin. Shown in the tray from "
    "above, a lemon wedge on the rim.",

"ferakh_shish_tawook":
    "Egyptian shish tawook: CUBES of marinated chicken breast, pale gold with "
    "charred edges, threaded onto skewers alternating with squares of green "
    "pepper and onion, laid over a bed of white rice. Distinct cubes on "
    "skewers, NOT whole pieces of chicken and NOT minced kofta. A lemon wedge "
    "and a small bowl of garlic sauce beside.",

"samak_meshwi":
    "Egyptian grilled fish: a WHOLE fish, head and tail on, skin scored "
    "diagonally across the body and charred along the scores from the grill, "
    "the flesh at the cuts showing white. Lying on a plate with lemon wedges "
    "and a scatter of chopped parsley, a small bowl of tahini sauce beside "
    "it. A whole fish, not a fillet.",

"samak_bil_forn_khodar":
    "Egyptian oven-baked fish with vegetables: a whole white fish laid in an "
    "oven tray on a bed of sliced potato, carrot, zucchini and tomato, the "
    "fish skin lightly browned, the vegetables softened and caught with "
    "colour at the edges, everything glossy with oil and lemon. Shown in the "
    "tray from above. Slices of lemon tucked along the fish.",

"gambari_bel_toum":
    "Egyptian garlic shrimp: PEELED pink-orange shrimp, curled into tight "
    "commas and glossy, tumbled in a shallow pan with a great deal of chopped "
    "garlic, chilli flakes and lemon, the oil turned golden-red around them. "
    "The shrimp must be distinctly curled and pink, NOT grey and NOT in "
    "shells. Chopped coriander and a lemon half.",

"ruz_bel_gambari_wel_khodar":
    "Egyptian shrimp and vegetable rice: white rice through which curled "
    "pink shrimp, diced zucchini and carrot are visibly distributed and "
    "sitting proud of the grains rather than buried, in a wide shallow dish. "
    "The shrimp must be clearly visible and pink against the pale rice. "
    "Chopped parsley and a lemon wedge.",

"kabab_halla":
    "Egyptian kabab halla: CHUNKS of beef, dark brown and glossy, braised "
    "slowly in a deep pot with a great quantity of sliced onion that has "
    "collapsed to a soft brown tangle around them, in a dark reduced sauce. "
    "It is chunks of beef in onions, NOT grilled kebab and NOT mince. Shown "
    "in the pot, a cinnamon stick visible, white rice in a bowl beside.",

"lahma_bel_basal":
    "Egyptian beef with caramelised onions: chunks of slow-cooked beef in a "
    "deep glossy dark-brown sauce made almost entirely of onions cooked down "
    "until they have melted into a sweet brown tangle around the meat. Very "
    "dark and very glossy, with no tomato red in it at all. Served in a "
    "shallow bowl, white rice beside.",

"arnab_bel_tomatem":
    "Egyptian rabbit in tomato sauce: jointed pieces of rabbit - smaller and "
    "leaner than chicken, with slender bones visible at the joints - braised "
    "in a thick brick-red tomato and onion sauce in a shallow pot, the meat "
    "pale and browned at the edges. Chopped parsley over the top, white rice "
    "in a bowl alongside.",

"sujuk_bel_salsa":
    "Egyptian sujuk in tomato sauce: thick COINS of dark red spiced sausage, "
    "sliced on a slight diagonal and browned at the cut faces, their fat "
    "having tinted the surrounding thick red tomato sauce a deeper orange-"
    "red, in a shallow pan with softened onion. Distinct sausage slices, NOT "
    "whole links and NOT crumbled. Baladi bread beside.",

"batates_bel_lahma":
    "Egyptian potato and meat stew: large CHUNKS of potato holding their "
    "shape alongside chunks of braised beef in a thick brick-red tomato "
    "sauce, in a shallow pot. The potato pieces must stay distinct and "
    "angular rather than collapsing into the sauce. Chopped parsley over the "
    "top, baladi bread beside.",

"fasolia_beida_bel_lahma":
    "Egyptian white bean and beef stew: whole pale cream-white beans holding "
    "their shape, suspended with chunks of braised beef in a warm terracotta "
    "tomato broth in a deep bowl, the broth light and slightly translucent "
    "rather than thick. The beans stay whole and individual. A lemon wedge "
    "and baladi bread.",

"ruz_be_lahma":
    "Egyptian one-pot rice with meat: white rice tinted warm gold-brown by "
    "tomato and spice, with chunks of braised beef sitting on and through it, "
    "served mounded in a wide shallow dish. Whole cardamom pods visible among "
    "the grains. The rice must read as distinct grains rather than a risotto.",

"ruz_bel_ads_wel_basal":
    "Egyptian rice and lentils: white rice mixed through with small dark "
    "BROWN lentils so both are clearly visible as separate grains, mounded in "
    "a wide dish and topped with a generous heaped pile of deep amber CRISPY "
    "FRIED ONIONS. Brown lentils, not green peas. The fried onion on top is "
    "the point of the dish. No tomato sauce - this is not koshari.",

"freekeh_bel_ferakh":
    "Egyptian freekeh with chicken: a mound of GREEN-BROWN cracked freekeh, "
    "smoky and distinctly greenish, with browned bone-in pieces of chicken "
    "laid on top and toasted nuts scattered over. The freekeh's green-brown "
    "colour is what distinguishes it from rice and must read clearly. Served "
    "in a wide shallow dish.",

"macarona_bechamel":
    "Egyptian macarona bechamel: a baked pasta tray cut into a square portion "
    "so the CROSS-SECTION is visible, showing three clear layers - penne at "
    "the base, a dark spiced minced beef layer through the middle, and a "
    "thick pale golden bechamel top baked to a blistered brown crust. The "
    "layers must be visible in the cut face, not a uniform white casserole.",

"sayadeya":
    "Egyptian sayadeya: a bed of CARAMEL-BROWN rice deeply coloured by fried "
    "onion and fish stock, never white rice, with two whole pan-fried white "
    "fish on top, skin crisp and golden, scattered with more fried onion and "
    "toasted pine nuts. A lemon wedge and a small bowl of tahini sauce.",
}

# ------------------------------------------------------------------ soupStew

BRIEFS.update({

"shorbet_ads":
    "Egyptian lentil soup: a deep bowl of SMOOTH, THICK, GOLDEN-ORANGE "
    "pureed red lentil soup, velvety and uniform, with a swirl of cumin oil "
    "and toasted cumin on the surface. NOT a broth with whole lentils "
    "floating in it. A lemon wedge, fried bread croutons and a spoon.",

"shorbet_kousa":
    "Egyptian creamy zucchini soup: a deep bowl of SMOOTH PALE GREEN puree, "
    "uniform and velvety with no chunks at all, a swirl of cream drawn across "
    "the surface and a few drops of olive oil beading on top. It is a blended "
    "soup, NOT a broth with vegetable pieces in it. Croutons and a spoon.",

"shorbet_khudar":
    "Egyptian mixed vegetable soup: a clear golden broth in a deep bowl with "
    "CHUNKS of carrot, potato, zucchini and green beans clearly visible and "
    "holding their shapes, suspended in the liquid. It is a chunky broth, NOT "
    "a blended puree - every vegetable identifiable by its own colour and "
    "cut. Chopped parsley, a spoon.",

"shorbet_loubia_bayda":
    "Egyptian white bean soup: a deep bowl where whole pale cream-white beans "
    "hold their shape, suspended in a warm terracotta orange-red tomato broth "
    "that is light and slightly translucent rather than thick, with soft "
    "pieces of onion and tomato visible through it. A lemon wedge on the "
    "saucer and torn baladi bread beside.",

"shorbet_gambari":
    "Egyptian shrimp soup: a clear red-gold tomato broth in a deep bowl with "
    "curled PINK-ORANGE shrimp sitting proud of the surface, whole and "
    "clearly visible rather than submerged, with chopped fresh coriander "
    "scattered over. The pink of the shrimp against the red broth is what it "
    "reads on. A lemon wedge.",

"shorbet_freekeh_bel_ferakh":
    "Egyptian freekeh chicken soup: a golden broth thickened with GREEN-BROWN "
    "cracked freekeh grains visibly suspended through it, with shredded "
    "chicken and slices of carrot. The freekeh's distinctive smoky "
    "green-brown colour must read against the broth. A lemon wedge, a spoon.",

"shorbet_lisan_asfour":
    "Egyptian lisan asfour soup: a golden chicken broth full of tiny "
    "RICE-SHAPED orzo pasta grains, pale and distinctly separate, suspended "
    "densely through the liquid, with small pieces of carrot and shredded "
    "chicken. The little pasta grains must be individually visible. Chopped "
    "parsley and a spoon.",

"shorbet_hamam":
    "Egyptian pigeon broth: a clear deep-golden broth in a bowl with pieces "
    "of dark pigeon meat and whole cardamom pods and bay leaves floating "
    "visibly in it. The broth must read as clear and glossy rather than "
    "cloudy or thickened. A lemon wedge and a spoon.",

"kobeba_shorba":
    "Alexandrian kobeba soup: a red tomato broth in a deep bowl holding "
    "several TORPEDO-SHAPED kibbeh - pointed ovals of fried bulgur shell "
    "stuffed with minced beef, deep golden-brown and craggy - half-submerged "
    "so their pointed ends show above the surface. The torpedo shape is the "
    "signature. One broken open beside the bowl showing the meat filling.",

"loubia":
    "Egyptian loubia: whole black-eyed peas, cream-coloured with their "
    "distinctive black eye clearly visible on each one, holding their shape "
    "in a thick brick-red tomato sauce with chunks of braised beef, in a "
    "shallow pot. The black eye on the beans is what identifies them. "
    "Chopped coriander, baladi bread beside.",

"fasolia_khadra":
    "Egyptian green bean stew: whole GREEN BEANS staying distinctly green and "
    "holding their length rather than collapsing, half-submerged with chunks "
    "of braised beef in a loose orange-red tomato sauce in a shallow pot. The "
    "green of the beans against the red sauce is the contrast the dish reads "
    "on. Chopped parsley over the top.",

"yakhnet_bettengan":
    "Egyptian eggplant stew: thick rounds and chunks of EGGPLANT keeping "
    "their dark purple-black skin at the edges while the flesh has gone soft "
    "and translucent, in a thick brick-red tomato and garlic sauce in a "
    "shallow pot. The dark skin on each piece is what identifies it as "
    "eggplant. Chopped parsley, baladi bread beside.",

"yakhnet_kousa_bel_lahma":
    "Egyptian zucchini and beef stew: thick rounds of zucchini, pale green "
    "skin at the rim and softened flesh in the middle, holding their disc "
    "shape alongside chunks of braised beef in a brick-red tomato sauce in a "
    "shallow pot. The zucchini rounds must stay distinct rather than melting "
    "into the sauce. Chopped parsley.",
})

# ---------------------------------------------------------------------- side

BRIEFS.update({

"roz_bel_sha3ria":
    "Egyptian rice with vermicelli: white rice mounded in a dish, shot "
    "through with short strands of VERMICELLI toasted to a deep golden brown "
    "and clearly darker than the rice around them. The contrast between the "
    "browned noodles and the white grains is the whole point. Glossy with "
    "butter, served as a mound.",

"roz_mo3amar":
    "Egyptian roz mo'ammar: baked rice with milk, the surface formed into a "
    "GOLDEN BROWNED CRUST with darker blistered patches where it caught in "
    "the oven, the rice beneath set firm and creamy. Served in the baking "
    "dish with one portion lifted out so the cross-section shows the pale "
    "creamy rice under the browned top. Baked and crusted, NOT loose steamed "
    "rice.",

"bessara":
    "Egyptian bessara: a SMOOTH THICK PALE GREEN puree of dried fava beans "
    "blended with dill and coriander, spread flat in a shallow dish with the "
    "back of a spoon and dimpled into a well holding a pool of olive oil, the "
    "way hummus is served. A smooth green dip, NOT a soup and NOT chunky. "
    "Fried onion scattered over, torn baladi bread beside.",

"homos_bel_tahina":
    "Egyptian hummus: a SMOOTH PALE IVORY puree of chickpeas and tahini, "
    "spread in a shallow bowl and swirled into a spiral groove with the back "
    "of a spoon, a pool of olive oil in the centre well, a few whole "
    "chickpeas and a dusting of paprika and cumin on top. Smooth, NOT chunky "
    "and NOT a bowl of whole chickpeas. Torn baladi bread.",

"baba_ghanoug":
    "Egyptian baba ghanoug: a SMOKY GREY-BEIGE eggplant and tahini dip, "
    "slightly coarse rather than perfectly smooth so you can see it was "
    "mashed, spread in a shallow bowl with a swirled groove and a pool of "
    "olive oil, scattered with chopped parsley and red flecks of paprika. The "
    "colour is muted grey-beige, NOT white and NOT green. Torn baladi bread.",

"tahina_salad":
    "Egyptian tahini salad: a smooth pale IVORY-CREAM tahini sauce loosened "
    "with lemon to a pourable ribbon consistency, in a shallow bowl, its "
    "surface dusted with cumin and scattered with chopped parsley. Paler and "
    "looser than hummus, with no chickpeas in it. Torn baladi bread for "
    "dipping.",

"dukkah":
    "Egyptian dukkah: a COARSE DRY CRUMBLE of crushed hazelnuts, toasted "
    "sesame seeds, cumin and coriander, mounded loose in a small shallow "
    "bowl, visibly granular and uneven with whole sesame seeds and nut "
    "fragments distinguishable. A dry loose mix, NEVER a paste, sauce or dip. "
    "A small dish of olive oil and torn bread beside it for dipping.",

"salata_baladi":
    "Egyptian country salad: finely DICED tomato, cucumber, green pepper and "
    "onion tossed together so the small cubes stay distinct and each "
    "vegetable is pickable by colour, dressed with lemon and oil and flecked "
    "with parsley. Small even dice, NOT wedges and NOT leaves. In a shallow "
    "bowl, a lemon half on the rim.",

"salata_malfoof":
    "Egyptian cabbage salad: finely SHREDDED pale green and white cabbage in "
    "long thin ribbons, tossed with garlic, vinegar and oil so it glistens, "
    "piled loosely in a shallow bowl. Fine shreds, NOT chunks or wedges. A "
    "lemon wedge on the rim.",

"salatet_khas_wel_khiar":
    "Egyptian lettuce and cucumber salad: torn pieces of crisp pale green "
    "romaine with thin rounds of cucumber tossed through, dressed simply with "
    "lemon and olive oil so the leaves glisten. Light and green and loose in "
    "a shallow bowl. A lemon wedge.",

"salatet_gazar_bel_lamoon":
    "Egyptian carrot salad: bright ORANGE finely julienned carrot piled in a "
    "shallow bowl, dressed with lemon and oil and scattered with dark raisins "
    "that contrast against the orange. The carrot must read as fine shreds, "
    "not chunks. A lemon wedge.",

"salatet_loubia":
    "Egyptian black-eyed pea salad: whole black-eyed peas, cream with their "
    "distinctive black eye visible on each, tossed cold with diced tomato, "
    "onion and chopped parsley and dressed with lemon and oil, in a shallow "
    "bowl. The black eye identifies the bean. Served cold, a lemon wedge.",

"salatet_freekeh":
    "Egyptian freekeh salad: GREEN-BROWN cracked freekeh grains, smoky and "
    "distinctly greenish, tossed cold with diced tomato and a great deal of "
    "chopped parsley, dressed with lemon and olive oil, in a shallow bowl. "
    "The grains stay separate and individually visible. A lemon wedge.",

"batates_mekabkaba":
    "Egyptian spiced potato: CUBES of potato fried until the edges are deep "
    "golden and crisp while the insides stay soft, tumbled in a pan with "
    "garlic, cumin and coriander so they are dusted with spice. Distinct "
    "browned cubes, NOT wedges and NOT mashed. Chopped coriander over the "
    "top, a lemon wedge.",

"batata_mashwiya_bil_furn":
    "Egyptian roasted potato wedges: thick WEDGES of potato with skin left on "
    "one edge, roasted until deep golden and blistered at the corners, "
    "arranged in an oven tray and dusted with cumin and coriander. Wedges "
    "with visible skin edges, NOT cubes and NOT chips. Chopped parsley, a "
    "lemon wedge.",

"torshi":
    "Egyptian torshi: brightly coloured pickled vegetables in a glass jar - "
    "batons of turnip stained VIVID MAGENTA-PINK by beetroot, orange carrot "
    "sticks, and pale cucumber - packed together so the colours contrast "
    "sharply. The hot pink turnip is the signature of Egyptian pickles and "
    "must be clearly present. Whole garlic cloves among them.",

"zaytoun_bel_toum":
    "Egyptian marinated olives: whole green and black olives glossy with "
    "olive oil in a small shallow bowl, tossed with sliced garlic, strips of "
    "lemon peel and red chilli flakes clearly visible among them. Whole "
    "olives with stones in, NOT sliced and NOT pitted rings.",
})

# ------------------------------------------------------------------- dessert

BRIEFS.update({

"om_ali":
    "Egyptian om ali: a bread-and-pastry milk pudding baked in a shallow "
    "dish. The surface is TORN PUFF PASTRY that has risen into uneven peaks "
    "and ridges with deep shadow between them - deliberately craggy and "
    "three-dimensional, never a flat smooth disc. The raised edges are "
    "blistered and caramelised to a warm golden brown while the hollows stay "
    "pale and milk-soaked. Cream bubbles up between the pieces. Generously "
    "studded with flaked almonds, whole pistachios, raisins and coconut "
    "sitting proud on the surface, not sunk into it. One corner scooped out "
    "to show the soft soaked pastry layers underneath.",

"basbousa":
    "Egyptian basbousa: a golden semolina cake soaked in sugar syrup, cut "
    "into diamond pieces in a round tray, each diamond topped with a single "
    "blanched almond, the surface glossy with syrup and evenly pale gold, "
    "never dry.",

"basbousa_bil_asal":
    "Egyptian honey basbousa: a golden semolina cake cut into diamonds in a "
    "round tray, each diamond crowned with a blanched almond, the surface "
    "visibly WET AND GLOSSY with honey syrup pooling in the cuts between the "
    "pieces, and a scatter of desiccated coconut. Deeper amber than plain "
    "basbousa from the honey. A small jug of honey beside.",

"kunafa_bel_ashta":
    "Egyptian kunafa: fine shredded golden-brown pastry threads baked crisp "
    "over a thick pale cream filling, cut into a wedge so the cream layer "
    "shows between the pastry, soaked in syrup and scattered with crushed "
    "pistachios. The threads must read as distinct fine strands, not a solid "
    "crust.",

"kunafa_bil_mikassarat":
    "Egyptian kunafa with nuts: fine shredded GOLDEN-BROWN pastry threads, "
    "each strand distinct, baked crisp over a dense layer of chopped mixed "
    "nuts, cut into a wedge so the nut layer shows through the middle. No "
    "cream layer at all. Glossy with syrup and heavily scattered with crushed "
    "pistachios on top.",

"roz_bel_laban":
    "Egyptian roz bel laban: a THICK SET RICE PUDDING in a shallow dish, "
    "dense enough to hold a spoon mark and keep a clean edge where it has "
    "been scooped, with short white rice grains visibly suspended all through "
    "a glossy ivory milk custard rather than dissolved away. NOT a thin "
    "drinkable milk and NOT a loose porridge. A lightly wrinkled skin across "
    "the top, dusted with cinnamon and scattered with crushed pistachios. "
    "Served cold, one side scooped out to show the dense body.",

"mehalabiya":
    "Egyptian mehalabiya: a SMOOTH SET MILK PUDDING, pure white and "
    "completely smooth with NO rice grains or texture of any kind, set firm "
    "enough to hold a clean edge, in a small shallow dish. Topped with "
    "chopped pistachios and flaked almonds and a few dried rose petals at the "
    "rim. Smooth and white is the whole point - this is not rice pudding.",

"mehalabiya_bel_asal":
    "Egyptian honey mehalabiya: a SMOOTH SET MILK PUDDING, white and "
    "completely smooth with no grains, in a small shallow dish, with a "
    "visible amber pool of HONEY spooned over the top running toward the "
    "edges, and chopped nuts scattered on the honey. Smooth white pudding "
    "under a clear amber glaze.",

"balouza":
    "Egyptian balouza: a translucent-white SET CORNSTARCH PUDDING, firmer and "
    "glossier than a milk pudding and faintly see-through at the edges, set "
    "in a small shallow dish, topped with chopped pistachios and almonds and "
    "a scatter of dried rose petals. Glossy and slightly translucent, NOT "
    "opaque and NOT creamy.",

"zalabya":
    "Egyptian zalabya: irregular ROUND BALLS of fried dough, craggy and "
    "golden-brown with knobbly uneven surfaces, piled in a bowl and drenched "
    "in clear amber sugar syrup that pools underneath and makes them glisten. "
    "Round craggy balls, NOT rings and NOT smooth doughnuts. Syrup still "
    "running off them.",

"balah_el_sham":
    "Egyptian balah el sham: short RIDGED LOGS of choux pastry, deep golden "
    "brown with pronounced lengthwise ribs from the piping nozzle and blunt "
    "cut ends, piled on a plate and soaked in clear sugar syrup so they "
    "glisten. The lengthwise ridges are the signature. Logs, NOT balls and "
    "NOT rings.",

"ghorayebah":
    "Egyptian ghorayebah: round shortbread cookies, VERY PALE - almost white "
    "or the faintest cream, deliberately not browned - with a smooth slightly "
    "cracked surface and a single whole blanched almond or pistachio pressed "
    "into the centre of each. Arranged on a plate. The paleness is the "
    "signature; a browned cookie is the wrong dish.",

"kahk":
    "Egyptian kahk: round domed cookies heavily dusted with POWDERED SUGAR so "
    "they look snow-covered, their tops marked with a pressed pattern of dots "
    "or ridges, arranged on a plate. One broken open showing a date filling "
    "inside. The thick white sugar dusting is the signature of Eid kahk.",

"qatayef_bil_furn":
    "Egyptian qatayef: small FOLDED HALF-MOON pancakes, one side pale and "
    "smooth, the other pocked with tiny holes from the batter, sealed along "
    "the curved edge and stuffed with chopped nuts, baked until golden and "
    "brushed with syrup. Folded half-moons, NOT flat pancakes and NOT open. "
    "One split to show the nut filling. Crushed pistachios on top.",

"halawet_tamr_bil_goz":
    "Egyptian date and nut bites: small dense BALLS of mashed date paste "
    "studded with chopped nuts, rolled in desiccated coconut or sesame seeds "
    "so their surfaces are textured white or golden, arranged on a plate. One "
    "cut in half showing the dark sticky date interior against the pale "
    "coating. Dense dark balls, not cake.",

"halawa_simsimiya":
    "Egyptian sesame brittle: flat BARS of set honey-and-sesame brittle, "
    "densely packed with whole pale sesame seeds so the whole surface reads "
    "as seeds bound in glossy amber, snapped so the broken edges are rough "
    "and show the seed texture in cross-section. Hard and glassy, NOT soft "
    "and NOT a cake.",
})
