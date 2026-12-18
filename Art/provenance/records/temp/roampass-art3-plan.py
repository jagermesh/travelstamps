import json,re,hashlib,struct
from pathlib import Path
ROOT=Path('.')
BRIEF=Path('docs/design-brief-art-3.md').read_text()
catalog={x['id']:x for x in json.loads(Path('Roampass/Resources/catalog.json').read_text())['places'] if not x.get('retired',False)}
BASE="Create an ORIGINAL premium Roampass painterly travel postcard illustration, 1672×941 pixels, wide 16:9 landscape, opaque full-bleed. Rich gouache/oil-paint atmosphere with visible restrained brush texture, layered atmospheric depth, elegant natural colors and a bold readable focal shape; consistent with the existing Roampass collection. A freely invented composition, not a copy, trace, adaptation or imitation of any identifiable photo, illustration or poster. No photograph, text, labels, signage, lettering, borders, logos, flags, official or UNESCO emblems, branded details, watermarks or graphic overlay."
RELIGIOUS=" For religious architecture, depict only the architecture and landscape; no added religious symbols, worshippers, ritual or devotional figures."
NAMED=" The named real landmark must be recognizable through its actual major architectural or geographic features, composed freely from the described viewpoint in original brushwork. Avoid recognizable copyrighted artworks, protected illumination or light shows."
GENERIC=" Entirely fictional, geographically plausible scene; do not depict any recognizable real landmark, city, branded resort or specific location."

A=[
"View the Eiffel Tower from a low angle across an invented curving Seine riverbank at hazy early morning; the tower's open iron lattice rises from a silvery city canopy, framed by green plane trees and reflected in loose blue water. Warm cream clouds, misty blue-grey buildings and muted gold accents, no light show.",
"Elizabeth Tower and its distinctive Gothic clock face, with the Houses of Parliament stretching behind it on the far bank of the Thames; view from low across moving water, tower tall in the right third. Cool morning mist lifts into peach daylight; golden stone and soft slate river wash. Clock face with stylized ticks, no readable digits or text.",
"Tower Bridge's twin stone towers and pale blue high walkways seen diagonally from the Thames, one tower closer and the bridge receding across the scene. Deep indigo water, distant atmospheric London skyline and a copper-pink dawn behind pale cloud.",
"Colosseum seen from a freely composed low street angle, its oval ancient exterior and repeated arched stone tiers clearly visible, with a partly broken wall profile. Late golden afternoon lights the travertine, scattered cypress greens and terracotta shadows; foreground old paving stones lead toward the ruin.",
"Leaning Tower of Pisa seen from a freely composed corner of the grassy piazza, clearly tilted with stacked white marble arcades; crop the peripheral cathedral architecture into the distance. Spring morning sunlight, brilliant blue Italian sky, green lawn and subtle creamy stone shadows.",
"St. Peter's Basilica with its monumental dome and classical colonnades at the end of a broad open stone square viewed from an oblique corner. Sunset warms the travertine and the sky transitions from soft rose to slate, with empty fountains and no religious figures or symbols.",
"Sagrada Família's distinctive intricate clustered spires rise above an invented leafy Barcelona garden foreground, seen from a diagonally offset viewpoint. Cool violet shadows and honey-colored stone with a clear blue midday sky; simplify details into original painterly architecture, without repeating any identifiable carvings or modern light shows.",
"Alhambra's red fortified Nasrid palace walls and towers on a wooded Granada hill, viewed across a winding cypress garden and distant snowy Sierra Nevada. Warm terracotta architecture against deep olive-green gardens, quiet autumn sunset and cool mountain layers.",
"Parthenon clearly identifiable by its classical Doric colonnade and partly ruined pediment, high above Athens on the rocky Acropolis; a freely invented viewpoint from a winding hillside path amid olive trees and wildflowers. Honey limestone catches late morning sunlight; distant city haze and cerulean sky.",
"Brandenburg Gate with its recognizable neoclassical colonnade and central silhouette, seen from an oblique perspective across a broad quiet paved plaza. Autumn evening light, warm sandstone and blue-grey cloud; no national flags or readable signage, keep the rooftop feature as a subtle silhouette.",
"Neuschwanstein Castle's white limestone walls, narrow towers and slate-roofed turrets rising from a steep wooded Bavarian ridge. View across an invented distant forest clearing with late-autumn golden foliage and layered Alpine peaks under pale blue morning haze.",
"Notre-Dame de Paris with twin square towers, pointed Gothic windows and flying buttresses seen from the Seine across an invented stone embankment. River reflections and lush Parisian trees, muted blue early evening sky and lamps suggested as small warm paint strokes; no light show or religious iconography.",
"Arc de Triomphe, recognizable monumental single arch and massive square piers at the end of a tree-lined avenue seen from an offset viewpoint; diffuse autumn sunlight warms creamy stone, while the wide avenue and distant buildings form soft atmospheric bands. No readable inscription, flags or traffic branding.",
"St. Basil's Cathedral's clustered onion-domed architectural forms in distinctive warm brick and painted geometric tones, viewed across an invented quiet expanse of paved square. Clear winter morning sky, cool blue snow shadows and warm reflected sunlight, no flags, added religious symbols or ceremony.",
"Taj Mahal's symmetrical white marble dome, smaller domes and four minarets seen across a freely composed garden with water channel, cypress-lined paths and morning mist. Pearl-white stone glows under pink and lavender sunrise, reflective turquoise water and deep emerald trees.",
"The Great Pyramid of Giza dominates a desert ridge with the other pyramidal forms distant behind it; foreground golden wind-sculpted sand and small limestone blocks, not a close replica of any photo. Dawn sunlight lights one giant triangular face, creating a decisive deep blue shadow across the second.",
"The Great Sphinx reclining on pale limestone in the foreground in deliberately unusual three-quarter profile, its head and lion-body silhouette distinct against the warm Giza desert, a distant pyramid softened by haze. Tangerine dawn, pastel sand and indigo shadow, no tourists or modern lights.",
"Petra's Treasury facade carved into rose sandstone, partially revealed through the tall winding Siq whose textured cliff walls frame the composition. Slanting golden midday light catches carved columns and pediment while the near canyon remains cool mauve and deep rust.",
"Burj Khalifa's unmistakable slender tapering tiers and needle-top silhouette from an invented Dubai waterfront park, with lower buildings held in misty distance. Warm desert dawn, reflective pale blue water, palms in foreground, glass tower catching cool lavender highlights; no light projection or branding.",
"Sydney Opera House's recognizable layered white sail-like roofs over dark harbor water, seen from an invented low shoreline viewpoint with eucalyptus in the foreground. Clear blue daylight, warm cream shells, rippling turquoise and sailboat silhouettes without insignia; free painted interpretation, no event projection.",
"Uluru's huge red sandstone monolith rises from the low Australian desert horizon, with broad rounded profile, vertical weathered fissures, spinifex tufts and scattered desert shrubs in the foreground. Copper sunlight and violet shadow under a vast pale blue sunrise sky; no people or restricted sacred features.",
"Great Barrier Reef aerial-style painted seascape, a sweeping chain of multicolored shallow coral formations and turquoise lagoons seen from above at a diagonal, with deep cobalt ocean merging into the horizon. Painterly organic reef shapes in emerald and sandy cream, brilliant sunlight and soft cloud shadows.",
"Christ the Redeemer's monumental recognizable statue silhouette, with open horizontal arms high on Corcovado, viewed from a distant invented angle across lush mountain folds and Rio's bay. Misty tropical sunrise, rose sky and layered emerald jungle; an architectural-landmark interpretation, no worshippers or added symbols.",
"Machu Picchu historic terraces and roofless Inca stone structures high on a ridge, steep emerald Huayna Picchu-style mountain rising behind them. Invent an elevated view from a nearby grassy terrace, morning clouds drifting through the valley, warm pale stone and deep green slopes.",
"Iguazu Falls' immense broad curtain of cascading water framed by dense subtropical rainforest, from a freely composed elevated viewpoint above mist-filled canyon branches. Warm sun rays through spray, emerald foliage and rich turquoise water; no tourist infrastructure or signs.",
"Victoria Falls as a huge nearly continuous white waterfall plunging into a deep narrow gorge viewed from an invented high basalt overlook. Floating veils of mist and a delicate rainbow across the deep blue-green river, warm copper light on dry African woodland.",
"Angkor Wat's five distinctive lotus-bud tower silhouettes and tiered sandstone architecture beyond a palm-fringed reflecting pool viewed from an asymmetrical angle. Pale pre-dawn violet and peach sky, muted gold stone and emerald water reflections; no worshippers or added religious symbols.",
"Forbidden City's recognizable crimson walls, sweeping yellow glazed raked roofs and orderly imperial palace courtyards, viewed from elevated corner of an invented courtyard with a few cypress trees. Fresh spring light, golden roof reflections, turquoise shadows and atmospheric distant hall silhouettes.",
"Temple of Heaven's unmistakable circular Hall of Prayer with triple blue tiled roof tiers and white marble terraces from a freely composed uphill garden angle. Morning mist through dark cypresses, cobalt blue roof against russet and cream architecture; no religious symbols or worship figures.",
"Terracotta Army archaeological excavation hall seen from a gently elevated invented viewpoint, repeated rows of ancient clay warrior statues and earth partitions receding into depth. Warm ochre archaeological setting, dramatic shafts of soft daylight, cool dusty background; historical sculptures only.",
"Potala Palace's massive recognizable stepped white-and-red facade climbs a rocky Lhasa hill with distant arid highland mountains. View from an invented low empty hillside with sparse grass; cold blue high-altitude sky and warm pale facade against atmospheric violet mountain shadows, no religious symbols or flags.",
"Himeji Castle's distinctive white plaster keep, layered dark tiled gables and stone terraces rise above an invented flowering spring garden and moat. Misty early morning turquoise and peach sky, delicate blossom foreground, crisp cream-white focal architecture.",
"Mount Fuji's recognizable symmetrical snow-capped cone framed by an invented lakeshore with reeds and a quiet grove, reflected softly in still blue water. Clear early autumn dawn, rosy snow and cool lavender shadows; no famous framing composition or copied photograph.",
"Kinkaku-ji recognizable tiered Golden Pavilion beside its pond, original viewpoint low from an invented Japanese garden with pine branches and stepping stones framing the architecture. Gold and cream pavilion reflect in quiet jade water and autumn foliage under soft blue-grey sky; no religious symbols.",
"Borobudur's massive terraced stone monument with rows of stone bell-shaped stupas, from an invented elevated angle framed by tropical vegetation and distant volcanoes. Warm sunrise breaks through mist and the repeated dark stone domes lead toward the central summit; no added religious symbols or worshippers.",
"Hạ Long Bay's distinctive limestone karst towers protrude from jade-green water in many layers, seen from a freely invented inlet at calm dawn. A small anonymous wooden boat silhouette for scale; warm peach clouds and emerald dark foreground rocks in painterly mist.",
"Mount Everest's dramatic snowy pyramidal summit and steep Himalayan ridgelines from an imagined high glacier valley, a sweeping foreground of ice and rocky moraine leading into a majestic cold-blue peak. Dawn alpenglow lights upper slopes rose-gold while the valley remains sapphire shadow; no flags or climbers.",
"The Matterhorn's recognizable steep sharply angled pyramidal silhouette rises above rolling Alpine meadows and a small still alpine pond from a freely invented lower valley viewpoint. Clear crisp dawn, reflected pale snow, rich grassy greens and violet mountain shadows.",
"Niagara Falls' great curving Horseshoe Falls seen from an elevated invented river viewpoint, wide emerald torrent dropping into immense white spray under early sunlight, with wooded banks on either side and a hazy misty horizon.",
"CN Tower's distinctive tall concrete shaft and circular observation pod above Toronto's waterfront seen from an invented island shoreline, reflections in Lake Ontario. Late summer blue evening, pale gold sun catching the tower and deep slate urban skyline; no light projection or branding."
]
B=[
"Palace of Versailles long symmetrical classical golden-stone palace facade and ornate rooflines seen from an invented diagonal garden path, foreground formal clipped hedges and a quiet reflective basin. Warm spring dawn with soft violet cloud shadows; no statues as focal subjects, signs or emblems.",
"Mont-Saint-Michel's remarkable compact medieval Abbey spire rising from a tidal island village viewed from far across gleaming wet sand flats with winding tidal channels. Warm peach sunset and atmospheric blue-grey stone, vast coast and wind-swept grass; no religious symbols.",
"Mont Blanc as a broad huge snowy massif with overlapping Alpine peaks, viewed across a deep glacial valley with an invented hillside meadow and a tiny stream. Pale rose early-morning snow highlights and cool slate shadows, airy distant clouds and richly textured rock.",
"Buckingham Palace's identifiable long neoclassical facade viewed across an invented leafy London park edge, grand iron gates suggested without coats of arms, broad architecture clear in warm evening light. Cool stone shadows and golden tree foliage; no flags, guards or royal emblems.",
"Westminster Abbey's tall Gothic twin towers, pointed arched windows and elaborate flying architectural forms viewed from an invented garden-corner street. Soft spring rainfall has left reflective stone paving under muted cream-gold architecture and blue-grey clouds; no religious iconography.",
"Windsor Castle's monumental round keep and long stone castle walls from an invented low river-valley vantage, green woodland and fields sweeping toward its high hill. A bright late-afternoon sky and warm creamy limestone contrast with dark emerald trees; no flags or coats of arms.",
"Giant's Causeway's recognizable polygonal black basalt columns stepping dramatically toward the sea from an original low coastal viewpoint, spray and tide pools in the foreground. Blue storm-clearing sky, golden light breaking onto angular basalt, mossy olive highlights.",
"Edinburgh Castle crowned atop rugged Castle Rock, from an invented distant hillside viewpoint with layered old-town roofs at the bottom of the frame. Brooding blue-grey clouds with a shaft of warm autumn light across stone stronghold and russet vegetation; no flags or heraldry.",
"Trevi Fountain's recognizable Baroque facade and cascading pale stone fountain structure seen at early day from a quietly empty oblique piazza. Turquoise water, cream travertine and blue-grey architectural shade; distant carved figures as understated integrated architecture, no added lettering.",
"Roman Pantheon's distinctive deep classical portico and substantial round rotunda viewed from an invented quiet piazza at a diagonal, columns catch warm spring sun and masonry fades into cool shadow. Muted ochre, lavender-blue sky and textured old stone paving.",
"Pompeii's ancient ruined Roman street, standing columns and weathered red-and-grey stone walls lead toward the unmistakable low silhouette of Vesuvius rising beyond. Invented open archaeological vista under honey late-afternoon sun, terracotta and pale sandy tones.",
"Milan Cathedral's recognizable elaborate white Gothic pinnacles, delicate spires and dramatic facade viewed from an offset angle across an open piazza, early dawn sky pale violet. Marble architecture glows cream and rose; no crowds, readable inscriptions or religious symbols.",
"Mount Vesuvius' distinctive broad double-peaked volcanic form viewed across an invented Bay of Naples coastal foreground with stone walls and citrus trees. Cool sea mist yields to warm afternoon sun on brown-green slopes, no eruptions or spectacle.",
"Mount Etna's long conical mountain profile rises above an imagined Sicilian vineyard hillside and broad dark volcanic rock fields, snow lingering around summit under a luminous sunrise. Brown lava textures, sage green orchard terraces and warm orange sky.",
"Cologne Cathedral's two very tall Gothic spires and elaborate dark stone exterior centered in an imagined distant Rhine embankment viewpoint, reflections of the city in slate river water. Soft copper evening sky contrasts with massive dark architecture; no religious symbols.",
"Prague Castle's recognizable long hilltop palace complex and cathedral towers viewed from an invented Vltava riverbank with terracotta roofs and quiet green island trees. Golden fall twilight, atmospheric purple city silhouettes and cool tranquil water.",
"Charles Bridge's long historic stone arches and recognizable Gothic bridge tower seen from an imagined low Vltava embankment, reflected in luminous river water. Golden-hour cream masonry against terracotta city roofs and soft blue-violet mist; no foreground statues as subjects.",
"Stari Most's distinctive single tall Ottoman stone arch spans turquoise Neretva river between tightly packed historic limestone houses, viewed from an invented riverside terrace with greenery. Bright afternoon sun and dramatic cool arch shadow beneath warm roofs.",
"Moscow Kremlin's red fortress wall and distinctive tall towers visible from an invented quiet riverbank at morning, walls brush-lit as russet accents against cool slate river haze and autumn trees. No flags, added religious symbols or state emblems.",
"Sultan Ahmed Mosque's recognizable large central dome, cascading smaller domes and six slender minarets viewed from a freely composed garden path with cypress and fountain silhouettes. Soft dawn rose and blue sky, muted stone colors and atmospheric depth; no worshippers or symbols.",
"Ephesus' distinctive Library of Celsus facade with stacked classical columns and richly carved stone, seen from an imaginary sunlit archaeological approach with fragments of marble and olive trees. Warm sandstone light, deep cool violet doorway shadows, open blue sky.",
"Dome of the Rock's recognizable octagonal blue-tiled building and broad golden dome viewed from an invented empty courtyard corner with olive trees at early sunrise. Glowing gold against soft azure and cream stone, architecture only without inscriptions, worshippers or added religious symbols.",
"Al-Masjid Al-Haram's expansive white stone arcades and slender paired minarets, a distant original high viewpoint emphasizing monumental layered architecture and distant rocky Makkah hills. Warm desert morning mist, cool pale marble, no worshippers, sacred objects as focal subject, symbols or lettering.",
"Abu Simbel's recognizable monumental sandstone temple front with four colossal seated rock-cut figures carved into a broad desert cliff, viewed from a freely invented Lake Nasser shoreline slope. Warm amber sunrise, red-brown stone and cool slate shadows, historical architecture only.",
"Mogao Caves' recognizable cliffside Buddhist cave complex with tiered projecting wooden pavilion in the arid Dunhuang landscape; original elevated view from a dry rocky path across the canyon. Sunlit pale ochre cliffs, terracotta timber and blue-grey sky; no religious symbols or figures.",
"Summer Palace's recognizable Chinese pavilion architecture on Longevity Hill above a quiet Kunming Lake, from an invented garden shoreline with willow branches and soft mist. Warm glazed roof accents and muted emerald landscape reflected in jade-blue water; no flags or signage.",
"Leshan Giant Buddha's recognizable monumental sitting stone sculpture carved into a red cliff above the confluence, seen across a freely composed forested distant riverbank. Deep emerald hills, cool jade water and warm ochre cliff; historical carved landmark only, no worshippers or added religious symbols.",
"Harmandir Sahib's recognizable golden tiered temple architecture in the middle of a broad tranquil reflecting pool, seen from an original off-axis walkway across pale marble courtyards. Warm amber dome and pale-blue morning haze, architecture only, no symbols or worshippers.",
"Shwedagon Pagoda's distinctive high bell-shaped golden stupa and surrounding smaller spires from a freely composed empty garden terrace below. Warm sunset gleam and soft dusky violet sky, painterly golden architecture against tropical foliage; no worshippers or added religious symbols.",
"Bangkok Grand Palace's remarkable ornate rooflines and golden tiered towers seen diagonally from an invented tropical garden courtyard. Golden late afternoon reflections, emerald trees and saturated terracotta roofs, decorative forms simplified and no religious iconography, flags or symbols.",
"Gyeongbokgung's recognizable wide palace hall with dark green layered roof and red wooden columns, beyond an imagined stone courtyard with a pine and distant mountain ridges. Crisp Korean autumn light, russet leaves and muted cream sky; no symbols or readable signs.",
"Petronas Towers' recognizable paired silver stepped skyscrapers and connecting skybridge seen from an invented Kuala Lumpur park pond below. Soft tropical blue hour with cloud reflections, muted silver and green palm foliage; no corporate branding or light show.",
"Taipei 101's recognizable stacked segment silhouette and tapering top, rising above a freely composed greenspace and Taipei's lower skyline with distant low hills. Cool misty blue dawn and soft warm glazing highlights; no branded lighting or signs.",
"Tokyo Skytree's tall tapering lattice tower and circular observation decks seen above an invented urban canal lined with small gardens. Crisp late afternoon, steel blue tower and warm pink sky behind a subdued dense city; no branded lighting or signage.",
"Table Mountain's unmistakable long flat summit ridge rises beyond an imagined Cape Town coastal foreground with fynbos and smooth bay reflections. Sunrise paints the table's edge rose and gold with thin cloud spilling over the crest, the lower city soft and distant.",
"Mount Kilimanjaro's high broad snow-capped volcanic summit seen from a freely composed open East African savanna foreground, scattered flat-topped acacias and golden grasses, distant layers of foothills. Warm sunrise with a pink summit edge and blue mist around the base.",
"Galapagos Islands' dark lava coastline, low volcanic island shapes, turquoise shallow water and a resting marine iguana silhouette in an invented foreground tidepool. Strong clear tropical sun, cobalt sea and vibrant muted greens; no identifiable single island vista.",
"Sugarloaf Mountain's recognizable steep rounded granite peak beside Rio's bright bay seen from an invented sheltered shoreline with lush tropical foliage and distant city. Warm sunset rakes its rock, violet haze lies across blue water, no photos or signs.",
"Tikal's unmistakable stepped ancient limestone temple rising above a dense tropical jungle canopy from an imagined higher ruined terrace, with another temple silhouette faint in the middle distance. Low sun shafts through morning mist, warm pale stone and lush deep emerald.",
"Space Needle's distinctive slender tower and circular flying-saucer observation structure above Seattle skyline from an invented lakeside overlook with evergreen branches. Clear autumn dawn, blue-grey city haze and warm cream highlights; no corporate symbols or lit-up event facade."
]
C=[
"Paris from an imaginary elevated Seine-side roof garden: pale zinc mansards, narrow streets, broad river and the Eiffel Tower as a distant slender silhouette. Golden soft dawn, cream stone and slate reflections; the cityscape rather than one landmark is the focal story.",
"London from a freely invented high view along a bend of the Thames, traditional pale stone blocks, red brick roofs, Gothic tower silhouettes and contemporary glass towers in the distance. Misty blue morning with muted copper sun and reflective river.",
"New York City from an invented low East River shoreline across a dense Manhattan skyline, Art Deco and modern high rises layered together, tree-lined foreground greenway and silvery boat wakes. Clear autumn dawn, warm sky and deep slate-blue glass shadows.",
"Tokyo viewed from an imaginary hilltop garden overlooking a dense varied modern city, elevated train viaduct, distant needle-like tower and layers of smaller rooftops fading into mist. Spring dawn in pale pink and cool blue, street details stylized without signs.",
"Rome from a freely invented terrace above terracotta rooftops and curved historic streets, domed silhouettes and ancient arches scattered through the warm cityscape, cypresses foreground and distant hills. Honey golden twilight and muted lavender stone shadows.",
"Dubai from a fictional foreground marina garden looking across a dense futuristic cluster of slender towers with one distinctive far-off tall tapered silhouette. Morning desert haze, cool turquoise water and gold-glass highlights, no copied tower composition or flashy illumination.",
"Singapore's recognizably tropical city skyline seen from an invented lush waterfront boardwalk, modern office towers softened behind landscaped trees, warm pale sky and deep jade harbor. Afternoon rain-cleared light, no iconic copyrighted sculptures or signage.",
"Hong Kong's distinctive dense vertical high-rise skyline between steep green mountains and Victoria Harbour from an invented low ferry-side view, gentle water wakes and layered towers in mist. Blue evening and warm-window lights; no synchronized light show, lettering or logos.",
"Sydney harbor city scene seen from an invented leafy hilltop: broad blue bay, modern skyline, arch bridge silhouette in the middle distance and small white sail-roof shapes farther away. Warm clear spring morning, eucalyptus leaves and gentle boat wakes.",
"Rio de Janeiro's tropical urban coastline from an invented hill viewpoint, curved long beach, coastal apartment blocks, steep granite outcrops and inland mountains receding into warm mist. Sunrise colors on brilliant turquoise water and lush deep green foreground.",
"Istanbul across an imaginary Bosphorus ferry overlook, layers of terracotta roofs, domes and minarets on ridges, lively but uncluttered waterfront architecture and soft water reflections. Rich amber afternoon and distant violet-blue sky, no flags or symbols.",
"Venice from an invented quiet lagoon inlet, pastel narrow canal houses, a succession of small painted bridges and distant domed skyline reflected in rippling blue-green water. Pale golden dawn, atmospheric deep blue shadow, an anonymous gondola silhouette without marks.",
"Barcelona from a freely imagined park terrace, warm modernist ochre rooftops mixed with urban blocks and a distant cluster of characteristic spires, blue Mediterranean horizon behind. Late afternoon orange light and lush palms; no copied mosaics, signs or flags.",
"San Francisco from an invented hill garden with steep residential streets receding toward the bay, low city buildings contrasted with distinctive distant skyline and bridge silhouette. Coastal mist, muted coral roofs, silvery morning light and sage-green foreground.",
"Moscow from a freely imagined river bend overlooking historic red brick and pale stone architecture, clustered dome shapes and distant modern towers, trees framing the foreground. Cool winter twilight and warm windows, no state emblems, flags or religious symbols.",
"Prague from an invented hilltop orchard across the Vltava and long sweep of red-tile roofs, pastel facades and spired skyline, distant historic castle ridge and small bridge silhouettes. Golden autumn sunlight, river blue and misty violet background.",
"Kyoto from an invented wooded hillside looking over traditional tile-roof districts, a distant pagoda silhouette, modern low-rise city and misty surrounding hills. Cherry blossom accents and early spring morning pink light; no religious symbols or worshippers.",
"Cairo from an imagined Nile-side elevated viewpoint: broad river, dense ochre city roofs, slender architectural minaret silhouettes and very distant hazy desert hills. Warm rose sunrise, palm-green foreground and blue-grey water, no flags or symbols."
]
assert len(A)==40 and len(B)==40 and len(C)==18
def png_status(path):
    p=Path(path)
    if not p.exists():return 'pending',None
    data=p.read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n' and data[12:16]==b'IHDR' and struct.unpack('>II',data[16:24])==(1672,941) and data[-12:]==b'\x00\x00\x00\x00IEND\xaeB`\x82',path
    return 'existing_verified',hashlib.sha256(data).hexdigest()
religious_ids={12512,48435,2981,129846,9141,43473,125445,71229,270983,42798,5933,18068,4176,80541,172077,428858,43286,180422,464535}
def named_entries(priority,prompts):
    if priority in ('A','B'):
      chunk=BRIEF.split('Priority '+priority)[1].split('Priority '+('B' if priority=='A' else 'C'))[0]
      rows=re.findall(r'^\|\s*(.*?)\s*\|\s*(wd:Q\d+)\s*\|\s*(\w+)\s*\|$',chunk,re.M)
    else:
      chunk=BRIEF.split('Priority C')[1].split('Not in the catalog')[0]
      rows=[(name.strip(),id,None) for name,id in re.findall(r'([^,:]+?)\s+(wd:Q\d+)',chunk)]
    assert len(rows)==len(prompts)
    result=[]
    for (name,id,country),scene in zip(rows,prompts):
        p=catalog.get(id)
        file='Art/places/'+id.replace(':','_')+'.png'
        status,digest=png_status(file)
        entry={'kind':'named','priority':priority,'id':id,'name':name,'file':file,'status':status,'prompt':BASE+NAMED+(' '+scene)+ (RELIGIOUS if int(id[4:]) in religious_ids else '')}
        if country:entry['briefCountry']=country
        if p:
            entry['catalogName']=p['name'];entry['catalogCountryCodes']=p['countryCodes']
            if p['name']!=name or (country and p['countryCodes']!=[country]):entry['catalogNote']='Brief subject or country label differs from active catalog display; exact brief ID retained.'
        else:entry['catalogNote']='Brief ID absent or retired in current catalog; do not change ID without catalog review.'
        if digest:entry['sha256']=digest
        result.append(entry)
    return result
GEN={
'metropolis':{
'temperate':[
("River skyline at dawn","A fictional dense metropolis seen from low across a broad urban river; tiered masonry and glass high-rises rise from a band of waterfront trees, with a subtle unbranded tram viaduct farther back. Cool smoky-blue dawn, copper-pink highlights on windows and long reflections."),
("Autumn roofs and modern heights","From an invented high roof garden look over a dense historic quarter of russet roofs graduating toward tall contemporary towers on a distant ridge. Bright autumn afternoon, orange tree canopies, warm cream masonry and violet atmospheric city haze."),
("Harbour blue hour","An invented densely built coastal metropolis wrapping around a curved harbor, with layers of slender glass towers behind low wharves. Rich blue-hour indigo, scattered warmly lit plain windows, a few quiet boat silhouettes, no neon lettering."),
("Snow-lit urban canyon","A fictional modern high-rise district viewed along a broad snowy avenue, dense towers rising on either side and converging to a luminous gap in the sky. Late winter evening with silver snow, cool glass blues and warm window light.")
],
'subtropical':[
("Humid coastal megacity","Dense fictional high-rises above a palm-dotted urban bay, sweeping boardwalk in the foreground and distant low hills dissolving into humid air. Warm coral dawn, teal water, amber-reflected glass and atmospheric blue-green silhouettes."),
("Hillside metropolis","Imaginary subtropical city climbing a foothill, crowded ochre and white mid-rises layering into a tall glass business district, viewed from a garden ridge. Sunlit afternoon cloud bands, deep green slopes and warm stone."),
("After-rain boulevard","A fictional broad boulevard splitting a dense subtropical skyline, with wet stone and glass reflecting the first warm light after rain. Dark green roadside trees, subdued terracotta shopfront shapes without signs, rich dusky blue depth.")
],
'tropical':[
("Equatorial harbor towers","Imaginary tropical city encircling a cobalt harbor with dense slender glass towers, lush palms and mangroves framing the foreground and distant rainy-cloud silhouettes. Crisp morning after rain, silvery reflections and saturated but restrained emeralds."),
("Monsoon skyline","An invented tropical metropolis viewed high above a river delta, dense towers and colorful lower roofs softened by layered monsoon clouds. A bright golden opening in the storm sky creates painterly reflections, lush green island in foreground."),
("Tropical evening gardens","Fictional urban tropical skyline from a lush rooftop garden, palms and broad-leaf plants silhouetted against clusters of illuminated high-rise windows. Warm violet dusk and deep blue haze; no real buildings or identifiable structures.")
],
'boreal':[
("Northern winter harbor skyline","A fictional northern dense city across a half-frozen harbor, dark fir trees and snowy low warehouses in foreground giving way to a cluster of contemporary towers. Pale amber winter sun and cool violet-grey skyline, frosty reflected light.")
]},
'capital':{
'temperate':[
("Civic square in spring","A fictional capital's broad civic square framed by an invented restrained classical government building with low dome, balanced wings and colonnade. Flowering trees and open pavement foreground, pale spring sunlight and warm creamy stone; no flags or emblems."),
("Autumn civic boulevard","An imaginary governmental district seen down a broad ornamental tree-lined avenue toward a distant generic civic building. Gold autumn leaves, soft blue skies and elegant sandstone façades; architecture not resembling any capital landmark."),
("River embankment government quarter","An invented capital city with composed, understated civic halls along a wide river embankment, seen from a grassy opposite bank. Copper sunset and pastel buildings against cool blue water, formal but unbranded architecture."),
("Modern parliament gardens","Fictional low modern parliament-like public complex of angular stone and glass with an expansive public garden and peaceful reflecting pool. Crisp soft summer morning, cream and silver building surfaces, green lawns, no symbols.")
],
'boreal':[
("Snowy northern government hall","Invented northern capital civic quarter, dignified pale masonry hall with a dark roof behind an empty broad snowy square; fir branches frame the foreground. Blue winter dusk, glowing warm unmarked windows, atmospheric cold-grey stone."),
("Northern summer civic waterfront","Imaginary low-rise northern capital civic building with understated modern wood-and-stone design beside a cool river, planted lawns and birches. Long summer evening with soft golden low sun, slate sky and silver water.")
],
'subtropical':[
("Shaded civic plaza","Invented subtropical capital government hall with shaded arcades and modest dome in a broad stone plaza planted with palms and cypresses. Warm desert morning light, cream stone, turquoise shadows and distant urban haze."),
("Sunset capital boulevard","An imaginary subtropical capital's long formal boulevard from a raised viewpoint, lined with elegant pale public buildings and lush shade trees toward a generic cupola. Late sunset peach and violet, no flags or signs."),
("Civic terrace over hills","Fictional hillside capital with a dignified terraced civic district above a valley of whitewashed buildings and olive-green vegetation. Bright clear autumn afternoon, airy cream architecture and cool distant hills.")
],
'tropical':[
("Tropical administrative gardens","Invented tropical capital administrative hall with wide eaves and pale columned veranda behind a broad garden of palms, orchids and tropical shade trees. Brilliant morning light, warm cream and green with misty distant city."),
("Monsoon civic riverside","Fictional capital city civic quarter beside broad river, understated tall arcaded government building with sun-shading screens, reflections after tropical rain. Warm grey storm clouds, amber highlights, deep green foliage."),
("Tropical highland capital","An imaginary capital spread across green tropical highlands, low civic buildings encircling a dignified central square and lush hills beyond. Soft dawn fog, pink sky, ivory masonry, no flags or real landmarks.")
]},
'beach':{
'tropical':[
("Palm-fringed lagoon","A fictional crescent of soft cream sand curves around an aquamarine tropical lagoon, graceful coconut palms bending from richly layered foreground and transparent surf tracing white lines. Early clear morning, luminous blue water and airy clouds."),
("Tropical reef shoreline","From an invented elevated coastal path look across a long broad white-sand tropical beach beside a clear coral-colored reef lagoon. A few water-worn rocks and broad-leaf trees in foreground, vivid sea-green and cobalt under midday sun."),
("Warm sunset beach","Imaginary secluded tropical sandy bay with gently breaking waves, palm fronds silhouetted in the upper corner, wet sand glowing gold as the retreating tide reflects a peach-violet sunset. Quiet horizon and atmospheric islands."),
("Rain-cleared tropical cove","Fictional sandy tropical cove tucked between lush low headlands with pale turquoise surf and glistening sand after a quick shower. Clearing storm clouds with sun rays, richly textured emerald vegetation and cool water depths.")
],
'subtropical':[
("Subtropical dune bay","Imaginary broad arc of golden sand edged by coastal dune grass, scattered scrub and low sunlit hills rather than tropical jungle. Gentle turquoise surf, late afternoon golden light, soft hazy blue horizon."),
("Rock-framed warm beach","Invented sandy cove between pale rough cliffs and low hardy shrubs, quiet teal water curling between flat rocks and smooth dry shore. Crisp subtropical spring morning, warm cream sandstone and Mediterranean-style light without recognizable site."),
("Subtropical autumn shore","Fictional long pale beach viewed from a high sandy dune dotted with sea grasses, hardy palms far back and sweeping waves against a dusky violet horizon. Windy golden sunset and softly textured foam.")
],
'temperate':[
("Dune grass and cool surf","Imaginary temperate sandy shoreline seen from low through tall dune grasses, wide silver-blue surf and looping footprints softened by wind across cool pale sand. Early spring overcast with a clear bright horizon."),
("Cliff-backed sandy beach","Fictional temperate cove with pale sandy shore beneath grassy chalk-like sea cliffs; gentle rocky outcrops and cool turquoise foamy waves. A break in blue-grey clouds illuminates wet sand and soft green slopes."),
("Autumn seaside bay","An invented broad sandy temperate bay enclosed by dark green headlands and golden autumn grasses, viewed from a walking path along the dune edge. Late afternoon warm sun, cool slate waves and distant airy white clouds.")
],
'boreal':[
("Northern windswept beach","A fictional northern sandy beach with bleached driftwood, dune grasses, scattered dark coastal conifers and slow cold sea waves under a pale long summer evening. Silvery blue water, ochre sand, soft mist and distant rocky island forms.")
]},
'ski':{
'temperate':[
("Alpine chairlift morning","An imaginary ski resort with broad groomed snowy slopes, generic chairlift cables rising diagonally toward high peaks and a tiny distant chalet village in the valley. Bright clear winter morning, pale rose snow highlights and cool blue shadows; no branded lifts or signs."),
("Ski village blue hour","Fictional snow-filled ski valley, warm lights of humble timber chalets far below a winding white ski run and simple cable-car cabins overhead. Deep winter blue hour, warm amber windows, dark evergreen foreground."),
("Spring slope view","An invented temperate high mountain resort from an upper ski slope: wide open snowy pistes curve across greenish pine-covered hills with distant serrated snowy mountains. Crisp late winter sunshine, broad sky, glistening silver-white snow, unbranded infrastructure.")
],
'boreal':[
("Northern forest ski slope","Fictional northern ski resort with gentle snowy slope threading dark spruce forests, a simple chairlift and far-off village barely visible. Pale low winter sun and warm pine trunks contrast with icy blue snow."),
("Cold dusk cableway","An imagined boreal snowy ski slope under a soft pastel dusk, suspended generic cabins climbing toward a rounded forested mountain summit. Small amber lodge silhouette and heavily snowed fir branches frame the bottom."),
("Golden northern spring ski","A fictional open boreal ski run after late winter snowfall with broad rolling white slopes and spruce trees, a small unmarked lift line across the frame. Long low golden light and lavender snow shadows under clear crisp sky.")
],
'subtropical':[
("High subtropical alpine resort","Fictional exceptionally high mountain ski area in otherwise warm latitude: broad snow-filled slope above a dry brown-green alpine valley, dramatic rocky peaks and a modest generic chairlift. Harsh clear high-altitude sunshine, blue shadows, distant warm haze.")
],
'polar':[
("Arctic ski ridge","Imaginary polar ski resort on a nearly treeless snowy ridge, small simple lift pylons and compact snow-covered hut against huge Arctic mountains and icy sea horizon. Pale blue winter twilight with soft coral cloud accents; no logos, signs or crowds.")
]},
'sacred':{
'subtropical':[
("Arid hill sanctuary","A fictional neutral sacred architectural complex on a dry subtropical hillside, gently worn stone steps leading through a plain arched gate to a low-domed quiet courtyard, cypress and olive trees. Warm desert sunrise, pale stone and deep blue shade."),
("Domed courtyard","Imaginary neutral sanctuary with elegant simple dome and shaded archways surrounding a quiet reflective basin, tropical-subtropical palms outside. Muted golden afternoon stone, cool teal reflections and layered shadow, no motifs."),
("Mountain retreat path","A fictional small stone sacred retreat perched on an isolated subtropical cliff, simple terraced walls and timber roofline visible through a winding shaded mountain path. Soft morning haze, warm stone, deep olive hillside and pale sky.")
],
'temperate':[
("Quiet stone cloister","Fictional historic-looking sanctuary cloister viewed through plain stone arches across an empty garden courtyard filled with spring flowers. Soft rain-washed light on warm pale masonry and leaf-green gardens; no recognizable religious symbols."),
("Forest sanctuary stair","Imaginary neutral sacred building at the end of a stone stair ascending through a misty temperate maple and pine forest, layered dark timber roof and simple architectural gateway. Cool silver fog, warm autumn foliage, atmospheric perspective."),
("Meadow stone hall","Invented modest neutral sanctuary with understated tall plain stone walls and simple pitched roof in an open green meadow, an ancient tree framing foreground. Golden twilight and cool violet shadow; no iconography, worshippers or signs.")
],
'tropical':[
("Jungle stone sanctuary","Fictional ancient-looking sacred courtyard reclaimed by lush equatorial vegetation, plain carved stone walls and a quiet simple terraced hall with neutral geometry. Humid sunrise mist, warm grey stone, emerald plants and softly illuminated moss."),
("Tropical water sanctuary","Imaginary quiet sacred architecture with broad layered timber roof and empty stone walkway beside a pond under tropical palms. Warm clear golden morning reflected in green-blue water, no religious symbols, figures or recognizable building.")
],
'boreal':[
("Northern timber sanctuary","A fictional neutral wooden sanctuary with simple peaked roof and stone foundation standing in silent snow among tall spruce and birch. Low warm winter sunlight on timber, deep icy blue snow shadows and pale distant mountains.")
]},
'airport':{
'temperate':[
("Runway at sunset","Imaginary airport runway from outside the perimeter looking diagonally toward a generic unpainted commercial plane lifting off, low terminal silhouettes and distant city trees. Orange-pink sunset with cool blue tarmac shadows; no readable markings or airline livery."),
("Glass terminal sunrise","Fictional modern airport terminal's sweeping glass wall seen across a landscaped arrivals-side plaza; beyond, an unbranded airliner silhouette and jet bridge structures softly visible through glass. Cool silver morning, warm reflections, no signage or logos."),
("Apron and control tower","Imaginary airport apron seen from a freely composed elevated landscape angle, generic control tower and low terminal, anonymous white aircraft taxiing in the midground. Clear spring afternoon with green fields and pale blue sky; no markings, numbers or brands.")
],
'subtropical':[
("Coastal departure","Fictional subtropical seaside airport with an unbranded aircraft ascending over a distant warm blue sea, a runway and scrub grasses in foreground and subtle low terminal beyond. Warm golden morning haze, silver wings, teal water."),
("Desert terminal","Imaginary airport at the edge of a subtropical desert, angular glass terminal with a generic control tower among sandy hills. Late afternoon amber light with subtle reflections on a blank white parked plane, no names or logos.")
],
'tropical':[
("Tropical runway after rain","Fictional tropical airport runway crossing a verdant coastal plain, anonymous commercial airliner lifting into clearing monsoon clouds beyond palms and low hangar-like buildings. Rich teal green vegetation and pale silver runway reflections."),
("Island airport arrival","Imaginary tropical island airfield viewed from an elevated green hill, a slender runway beside turquoise ocean, small generic terminal and unbranded aircraft. Clear early sunlight, jade lagoon and white cloud layers, no specific islands.")
],
'boreal':[
("Winter runway lights","Imaginary northern airport at dusk surrounded by spruce-lined snowy field; anonymous white aircraft on a plowed runway and generic control tower in the distance. Blue winter twilight with small warm utility lights, no readable markings."),
("Subarctic glass terminal","Fictional boreal airport terminal of simple pale glass and metal facing a snow-dusted apron, an unbranded plane parked at distance and white hills beyond. Polar-latitude-like pale morning but conifers visible; lavender, cream and cool blues.")
]},
'themepark':{
'temperate':[
("Ferris wheel and gardens","An imagined entertainment park with a large simple unlabeled Ferris wheel behind garden paths and an abstract carousel canopy, colorful ornamental trees foreground. Golden late-afternoon light and muted joyful palette, no characters or recognizable park imagery."),
("Roller coaster twilight","Fictional theme park roller coaster looping high above landscaped hills, with small generic amusement structures along the lower horizon. Blue evening sky, small warm lights on rail structures, rich violets and russet accents, no recognizable ride designs."),
("Carousel in spring park","Imaginary springtime funfair with a plain striped circular carousel pavilion and distant twisting coaster rails, flower beds and trees framing an empty path. Warm cream sunlight, pale coral and sage green, no mascots, logos or text.")
],
'subtropical':[
("Seaside amusement silhouette","Fictional warm-climate entertainment park near an invented gulf, anonymous Ferris wheel and broad swooping coaster track silhouettes against turquoise water and palms. Orange-pink sunset and muted violet shadows."),
("Palm garden rides","Imaginary subtropical park of generic roller coaster rails with sunlit landscaped palms and unbranded colorful pavilion roofs. Bright clear midday, pastel coral and teal accents, no franchise characters or branded castles.")
],
'tropical':[
("Tropical illuminated funfair","Fictional tropical theme park from an invented elevated garden viewpoint, simple lit Ferris wheel and winding low coaster set amid palms under a soft rain-cleared night sky. Warm amber lights and deep blue-green jungle, no real park motifs.")
]},
'zoo':{
'temperate':[
("Woodland aviary","A fictional temperate zoo garden with a graceful generic glass-and-metal aviary dome surrounded by richly green trees and flower beds; a few small birds visible in flight inside. Clear spring morning, warm sunlight on structure and cool green shadows."),
("Flamingo pond and spring reeds","Imaginary zoological garden with a blue-green pond, small flock of stylized pale pink flamingos in a naturally landscaped enclosure, reeds and spring trees in layers. Morning warmth and airy depth, no cages as focal point or signs."),
("Temperate animal meadow","Fictional open zoo habitat of verdant grassy meadow with a few generically drawn deer or antelope silhouettes, woodland edge and unobtrusive simple enclosure boundaries in distance. Golden late afternoon, leafy greens and pale sky.")
],
'subtropical':[
("Giraffes on landscaped savanna","Imaginary warm-climate zoo with naturalistic landscaped savanna enclosure, two small graceful giraffes near generic acacia-like trees, subtly visible distant unobtrusive barrier. Warm afternoon light, ochre grasses and deep olive bushes."),
("Flamingos beneath palms","Fictional subtropical zoological garden around a broad pond with a few pink flamingos and palm-fringed reed habitat; distant neutral pavilion and walkway. Soft peach morning light, teal water and warm green foliage.")
],
'tropical':[
("Tropical aviary gardens","Imaginary lush tropical zoo habitat with a modest rounded generic aviary canopy and a few vividly colored but non-identifiable birds among palms and broad-leaf plants. Layered misty forest backdrop, diffused golden sunlight."),
("Elephant landscaped habitat","Fictional tropical zoological park with one or two generically painted elephants beside a shaded naturalistic pond and lush tropical foliage, subtle landscaping and no identifiable enclosure. Soft monsoon-cleared daylight, jade water and warm earthy shadows.")
]},
'garden':{
'temperate':[
("Botanical glasshouse","A fictional elegant botanical glasshouse of unbranded iron-and-glass arches framed by colorful perennial flower beds, curving gravel paths and deciduous trees. Bright spring morning, translucent panes and lush green foliage."),
("Formal garden reflecting pool","Imaginary formal temperate garden with geometrically clipped hedges, flower borders, a quiet rectangular pond and distant fictional small pavilion. Golden autumn light, reflective blue water and warm stone."),
("Cherry blossom path","An invented botanical garden with a winding pathway beneath flowering cherry-like trees, soft pink petals and layered bright spring greenery, distant stone footbridge. Early morning mist, floral warmth and delicate blue shadows.")
],
'subtropical':[
("Dry Mediterranean-style garden","Fictional warm subtropical botanical garden of terraced stone planting beds, cypresses, citrus and hardy flowering shrubs around a formal pond. Warm afternoon honey light, turquoise reflections and pale ochre paths."),
("Palm and succulent conservatory","Imaginary subtropical garden with curving brick path through palms, agaves and succulents toward an understated fictional glasshouse. Crisp morning sun and rich warm pale stone contrasted with emerald foliage.")
],
'tropical':[
("Lush bamboo and lotus garden","Fictional tropical botanical garden with shaded winding bamboo path opening onto a lush lotus pond, broad-leaf plants, palms and small anonymous timber footbridge. Soft humid morning mist, saturated natural emeralds and jade water.")
]},
'divesite':{
'tropical':[
("Sunlit reef wall","Fictional tropical underwater dive scene viewed horizontally along a richly colored irregular coral reef wall dropping into deep blue sea; shafts of sunlight illuminate stylized fish silhouettes in midwater. Teal-cobalt depth, warm muted coral pinks and ochres."),
("Blue hole from above","Imaginary tropical ocean blue hole seen from an aerial painterly angle, an almost circular deep cobalt pool enclosed by rings of turquoise reef and pale shallow sands. Sunlit glints, soft cloud shadows and organic coral forms."),
("Tropical wreck silhouette","Fictional weathered wooden vessel wreck resting deep on coral-rich tropical seabed, small drifting fish and shafts of sunlight through clear aqua water. Restrained blue and green palette with soft rust textures, not a historic real wreck.")
],
'subtropical':[
("Kelp and rocky reef","Imaginary subtropical underwater dive site, golden kelp strands sweep diagonally above a rocky reef ledge, fish silhouettes and small shafts of pale sun in green-blue water. Muted natural olive and slate blue depth."),
("Subtropical sea arch","Fictional dive landscape seen underwater toward a naturally eroded stone arch, soft corals on rocks and schools of anonymous fish in luminous clear teal water. Blue shadows and dappled warm sun, no divers or recognizable place.")
],
'temperate':[
("Cool temperate sea forest","Imaginary temperate underwater reserve with tall kelp forests and layered rock formations fading into dusky green-blue water, scattered fish silhouettes and cool bright surface light above. Rich olive and slate colors, soft painterly water haze.")
]},
'cavern':{
'temperate':[
("Grand limestone chamber","Fictional vast limestone cavern containing dramatic long stalactites and broad stalagmites, gleaming subterranean pool and a gentle natural shaft of daylight from distant roof opening. Deep warm grey and ochre stone against cool blue-green shadow."),
("Ice cave passage","Imaginary cool highland ice cave passage with sculptural blue-white translucent walls and a distant sunlight opening on rocky snow; foreground ice formations give depth and scale. Pale silver and cobalt, atmospheric natural texture.")
],
'subtropical':[
("Desert limestone grotto","Fictional arid-latitude cavern with layered warm sandstone and limestone formations, narrow shaft of sun illuminating delicate mineral pillars and a quiet shallow pool. Ochre-rust highlights, deep lilac shadows and rich stone texture."),
("Rock-cut architectural cavern","Imaginary neutral rock-cut cavern with broad unadorned stone columns and arch-like recesses carved into natural warm rock, light entering down plain weathered steps. No religious symbols or text; serene architecture and muted golden shadows.")
],
'tropical':[
("Jungle sinkhole grotto","Fictional lush tropical limestone cavern partly collapsed into a jungle sinkhole; a beam of natural sunlight falls onto a jade underground pool and long hanging roots. Emerald vegetation, cream-gray stone and rich blue underwater shadows.")
]},
'peak':{
'polar':[
("Arctic solitary summit","Fictional solitary jagged snow-and-ice mountain summit over immense glaciated polar terrain, dark ridges and blue crevasses leading toward the high focal peak. Low pink polar sunlight and broad luminous sky, no recognizable named summit.")
],
'boreal':[
("Northern pyramid peak","Fictional massive snow-capped pyramidal northern mountain rises above winding boreal conifer valley, small glacial stream and fir trees framing foreground. Cold dawn with honey snow highlights and ultramarine shadows."),
("Boreal volcanic peak","Imaginary high dark volcanic cone rising above broad spruce and tundra hillside, patchy pale snow at summit and windswept clouds. Golden low afternoon sun creates sweeping rocky shadow and airy distant mountain layers."),
("Northern ridge summit","Fictional rounded but imposing solitary northern mountain mass above a still glacial lake, patches of snow striate the dark rocky summit, birch and spruce in the foreground. Long summer evening, violet mountain haze and silver water reflections.")
],
'temperate':[
("Dramatic Alpine pinnacle","An invented sharp Alpine pinnacle summit dominates a deep green valley, sculptural slate rock with patchy snow, low meadow and scattered wildflowers foreground. Crisp dawn alpenglow, distant layered mountain shapes."),
("Broad limestone summit","Fictional enormous pale limestone peak with jagged ridge and angular cliffs rising above wooded rolling hills, seen from an imagined elevated lookout. Warm autumn light, cool blue-gray shadows and misty distant mountains."),
("Lonely snow pyramid","Imaginary symmetrical high snowy pyramid summit over a rocky moraine and a small reflecting tarn, one distant pine on the foreground slope. Clear spring day, bright icy-blue and cream alpine colors, no known peak silhouette.")
],
'subtropical':[
("Desert high summit","Fictional solitary massive craggy peak rising from dry subtropical foothills, layered warm limestone walls and sparse scrub in a high arid valley. Sunrise pink-orange highlights and violet cool shadow, atmospheric haze."),
("Warm latitude snow volcano","Imaginary exceptionally high snowcapped conical volcano with dry foothills and grassy plateau beneath at warm latitude, contrasting white summit and deep green-brown valley. Clear crisp high-altitude sunlight and soft peach clouds.")
],
'tropical':[
("Cloud forest summit","Fictional lone tropical high mountain peak emerging above a lush green cloud-forest ridge, dramatic rugged rock summit surfacing through layers of mist. Golden dawn shafts, deep emerald foreground and cool slate-blue heights."),
("Equatorial volcanic cone","Imaginary near-symmetrical high volcanic cone rising beyond dense tropical forest and a wide cultivated green valley, pale wisps of summit cloud. Warm orange dawn light, cool blue shadow and rich jade vegetation without resemblance to a known volcano.")
]},
'statepark':{
'temperate':[
("Quiet forest picnic lake","Fictional temperate regional park with a wooded shoreline picnic clearing, anonymous small timber picnic shelter and meandering footpath beside a calm blue-green lake. Warm spring morning, lush grass and layered leafy woodland."),
("Covered bridge trail park","Invented rolling-hills regional park with a modest rustic covered timber footbridge over a winding creek and trail extending into mixed woodland. Golden autumn light, russet leaves, warm wood and cool running water, no signs."),
("Woodland campground and trail","Imaginary wooded temperate regional park with a quiet campground clearing, two unobtrusive plain tents and established trail disappearing through trees, distant pond reflecting a blue morning sky. No brands or equipment logos.")
],
'boreal':[
("Northern lake picnic shore","Fictional boreal provincial park with dark spruce forest, rocky lakeshore and modest timber picnic shelter tucked among trees, a winding trail beside calm silver water. Long northern summer dawn, pale gold sun and misty blue depth."),
("Winter regional woodland","Imaginary boreal regional park in snowy season, simple unmarked trail shelter and footpath through birch and spruce toward a wide icy lake. Pale winter sunlight and warm wooden accents against blue-white snow.")
],
'subtropical':[
("Warm woodland creek park","Fictional subtropical state park with gently curving creek below wooded sandy rock ledges, small generic trail footbridge and shaded picnic clearing. Warm spring sunlight, olive-green vegetation, cool teal creek and ochre stone."),
("Cypress regional lake park","Imaginary subtropical protected regional park with calm shallow lake surrounded by cypress-like trees, simple unmarked wooden walkway and quiet picnic ground shaded by hardy palms. Soft amber sunset, green-blue water and distant atmospheric woodland.")
]}
}
ORDER=['metropolis','capital','beach','ski','sacred','airport','themepark','zoo','garden','divesite','cavern','peak','statepark']
EXPECTED={'metropolis':11,'capital':12,'beach':11,'ski':8,'sacred':9,'airport':9,'themepark':6,'zoo':7,'garden':6,'divesite':6,'cavern':5,'peak':11,'statepark':7}
def generic_entries():
    result=[]
    for cat in ORDER:
        assert sum(len(variants) for variants in GEN[cat].values())==EXPECTED[cat],cat
        for climate,variants in GEN[cat].items():
            for i,(name,scene) in enumerate(variants,1):
                file=f'Art/generic/{cat}_{climate}_{i:02}.png'
                status,digest=png_status(file)
                e={'kind':'generic','priority':'generic','biome':cat,'climate':climate,'name':f'{cat.title()} ({climate}): {name}','file':file,'status':status,
                   'prompt':BASE+GENERIC+' '+scene+ (RELIGIOUS if cat=='sacred' else '')}
                if digest:e['sha256']=digest
                result.append(e)
    assert len(result)==108
    return result
if __name__=='__main__':
    plan=Path('Art/art-round-3-plan.json')
    existing=json.loads(plan.read_text()) if plan.exists() else []
    existing_by_file={r['file']:r for r in existing}
    entries=named_entries('A',A)+generic_entries()+named_entries('B',B)+named_entries('C',C)
    assert len(entries)==206==len({r['file'] for r in entries})
    assert len({r['prompt'] for r in entries})==206
    # Preserve statuses and proof hashes recorded while the orchestrator is generating.
    for r in entries:
        prev=existing_by_file.get(r['file'])
        if prev and prev['status']!='pending':
            r['status']=prev['status']
            if 'sha256' in prev:r['sha256']=prev['sha256']
    plan.write_text(json.dumps(entries,ensure_ascii=False,indent=2)+'\n')
    print('entries:',len(entries),'named:',sum(x['kind']=='named' for x in entries),'generic:',sum(x['kind']=='generic' for x in entries))
    print('catalog notes:',[(x['id'],x['name'],x.get('catalogName'),x.get('catalogCountryCodes')) for x in entries if x.get('catalogNote')])
    print('completed:',[(x['name'],x['status']) for x in entries if x['status']!='pending'])
