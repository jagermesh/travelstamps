import json,re,pathlib,hashlib,struct
p=pathlib.Path('Art/art-round-4-plan.json')
if p.exists(): print('Existing plan preserved'); raise SystemExit
base="Original Roampass painterly travel postcard, wide 1672 x 941 pixels, 16:9, opaque full-bleed. Elegant detailed gouache/oil brushwork, atmospheric perspective, harmonized natural color, clear focal subject, freely composed; not a photograph or copy of any specific illustration. No text, logos, flags, official emblems, borders, watermarks, legible signs. "
groups=[
('A1','lighthouse',[('temperate',["White tapered lighthouse on a windswept rocky headland, Atlantic surf, golden evening clouds and coastal grass.","Brick cylindrical lighthouse above a small harbor mole, sailboats far away, crisp spring daylight.","Simple octagonal stone lighthouse on grassy dunes above a stormy coast, light breaking through slate clouds."]),('boreal',["Lonely pale lighthouse on a snow-dusted granite skerry, spruce-lined coast, muted rose winter dusk.","Red brick lighthouse overlooking cold gray sea and rocky islands, late autumn low sun."]),('subtropical',["Cream lighthouse above turquoise waves and limestone bluff, scrub pines and warm sunshine.","Slender white lighthouse on sandy cape, coastal grasses and palms, pastel sunset."]),('tropical',["Fictional lighthouse on green tropical peninsula above turquoise reef and palm-lined sea, hazy morning."])]),
('A2','castle',[('temperate',["Fictional stone hilltop castle with towers and layered walls on green ridge, spring morning.","Medieval fortress above a tranquil river, autumn foliage and warm dusk.","Walled fortified keep with round tower atop a misty wooded hill, gray-blue sky."]),('boreal',["Fictional stone fortress above snowy lake, birch and spruce, pale winter sun.","Northern brick fortress with round towers surrounded by autumn forest and river, calm overcast."]),('subtropical',["Warm sandstone fortress on rugged dry ridge, cypress and grasses, sunset.","Fictional walled hill castle overlooking blue sea and olive groves, bright afternoon."])]),
('A3','bridge',[('temperate',["Generic elegant steel suspension bridge across leafy river valley, early morning haze.","Fictional ancient stone arch bridge crossing a stream in autumn woodland.","Modern cable-stayed bridge over wide bay, pastel blue twilight."]),('subtropical',["Fictional pale stone multi-arch bridge across an olive-lined gorge, warm sun.","Elegant concrete arch bridge crossing blue coastal inlet, dry grasses and cypresses."]),('boreal',["Fictional narrow steel suspension bridge across snowy fjord, blue morning.","Stone arch bridge over woodland river, red autumn birches, low sun."]),('tropical',["Fictional arched concrete bridge crossing jade river through lush palms.","Generic cable-stayed bridge spanning tropical lagoon, monsoon clearing, reflections."])]),
('A4','ruins',[('subtropical',["Anonymous weathered columns in dry grass and olive grove, sandstone dusk.","Ancient ruined stone walls on a rocky hillside with wildflowers, no known landmark.","Fictional excavated courtyard and broken pillars overlooking desert hills, bright day."]),('temperate',["Anonymous ruined abbey walls among green grass and spring trees.","Old scattered stone settlement walls on autumn ridge, gentle mist."]),('tropical',["Fictional mossy stone terraces in dense tropical forest, light shafts, no iconic temple.","Anonymous ruined courtyard with broken stone walls among jungle vines, humid dawn."]),('boreal',["Weathered low stone ruins beside northern lake, birch forest and muted autumn sun."])]),
('A5','temple',[('subtropical',["Fictional peaceful stone temple pavilion courtyard, cypresses, soft warm light.","Neutral invented tiered timber temple among low hills and flowering shrubs."]),('temperate',["Invented timber temple and curved roofs in a maple garden, autumn morning.","Anonymous stone temple with modest pillared porch in spring woodland."]),('tropical',["Fictional stepped temple terrace amid palms, filtered sunlight.","Invented wooden temple pavilion by lotus pond, lush vegetation, no recognizable monument."])]),
('A6','tower',[('temperate',["Fictional freestanding stone belfry in a leafy town square, sunny spring.","Invented slim observation tower on wooded hill overlooking river, autumn dusk."]),('subtropical',["Fictional stone watchtower on coastal headland, turquoise sea.","Unbranded slender broadcast/lookout tower rising over dry hills, warm evening."]),('boreal',["Generic freestanding timber lookout tower above snowy northern forest, winter dawn."])]),
('A7','cathedral',[('temperate',["Fictional Gothic cathedral with pointed arches and twin spires in historic town square, spring.","Anonymous domed basilica above stone rooftops and leafy embankment, dusk.","Fictional Gothic church with single tall bell tower in autumn town, no identifiable landmark."]),('boreal',["Invented northern brick cathedral beside snowy town square, soft winter morning."])]),
('A8','mosque',[('subtropical',["Fictional mosque dome and slender minaret in quiet sandstone courtyard, warm light.","Invented domed mosque beside olive trees and turquoise water, hazy dusk."]),('temperate',["Anonymous mosque with small dome and two minarets in leafy river town, overcast spring light."])]),
('A9','gate',[('temperate',["Fictional historic stone gatehouse in fortified town wall, autumn trees.","Anonymous freestanding stone ceremonial arch in leafy civic square, spring light."]),('subtropical',["Fictional arched sandstone city gate and dry hillside, palms and warm sunset."])])
]
rows=[]
for batch,cat,climates in groups:
 for climate,scenes in climates:
  for i,scene in enumerate(scenes,1):
   file=f'Art/generic/{cat}_{climate}_{i:02d}.png'
   prompt=base+"Entirely fictional place, geographically plausible, no recognizable real landmark, no religious symbols or figures in worship. No aurora or auroral reflections. "+scene
   rows.append(dict(batch=batch,kind='generic',biome=cat,climate=climate,file=file,name=f'{cat} {climate} {i}',prompt=prompt))
city_scenes=[
"Spree River and Brandenburg Gate precinct, broad Berlin skyline with television tower, spring light.",
"Beijing rooflines and modern skyline seen across a broad landscaped park, distant traditional imperial roofs, hazy dawn.",
"Madrid rooflines, broad boulevards and ornate historic buildings in warm late afternoon.",
"Washington skyline across the Tidal Basin, cherry blossoms, Washington Monument and Capitol distant, no flags.",
"Vienna historic rooftops and recognizable St Stephen's Gothic spire, elegant Ringstrasse, autumn.",
"Los Angeles skyline from leafy hills with palms, distant San Gabriel mountains, hazy gold.",
"Chicago skyline across Lake Michigan, recognizable Willis Tower and waterfront park, bright morning.",
"Buenos Aires distinctive avenue and obelisk, leafy streets, warm sunset.",
"Saint Petersburg Neva embankment, classical facades and distant spire, pale winter light, no aurora.",
"Lisbon red roofs, Tagus and hillside city, spring light.",
"Bangkok Chao Phraya river, temple roof silhouettes and modern skyline, golden dusk.",
"Mexico City skyline and historic central architecture with distant mountains, clear morning.",
"Budapest Danube and recognizable parliament silhouette and Chain Bridge, soft evening.",
"Seoul skyline with Namsan tower and distant mountains, spring blossoms.",
"São Paulo dense skyline across leafy park, warm afternoon.",
"Shanghai Bund and recognizable Pudong skyline across Huangpu, early evening.",
"Amsterdam canal houses and narrow bridges, spring trees, soft morning.",
"Athens rooftops with distant Acropolis and hills, golden light.",
"Warsaw old town rooftops and modern skyline, autumn trees, river view.",
"Jerusalem historic limestone roofs and distant Dome of the Rock, quiet golden haze, architecture only.",
"Mumbai harbor skyline and distinctive Gateway of India silhouette, tropical haze.",
"Toronto skyline with CN Tower across Lake Ontario, late autumn.",
"Cape Town urban shoreline below Table Mountain, warm sunny morning.",
"Stockholm old town waterfront and colorful historic facades, clear northern summer light.",
"Copenhagen waterfront townhouses and copper roofs, warm dusk.",
"Kyiv hillside above the Dnipro, historic skyline with golden-domed monasteries, spring chestnut trees.",
"Brussels historic square rooflines and ornate civic architecture, morning.",
"Oslo harbor with modern waterfront and distant forested hills, crisp northern daylight.",
"Helsinki harbor and white cathedral skyline, pale northern evening.",
"Dublin River Liffey and Georgian facades, soft cloudy morning.",
"Kuala Lumpur green foreground and Petronas Towers, tropical daylight.",
"New Delhi broad green avenue and distant India Gate, winter morning haze.",
"Ottawa Parliament Hill across the river, colorful autumn trees, no flags.",
"Canberra planned lakeside city and parliament silhouette against hills, no flags.",
"Melbourne Yarra River and modern skyline, golden evening.",
"Boston skyline and historic brick waterfront across Charles River, autumn.",
"Philadelphia skyline and historic architecture along Schuylkill River, spring.",
"Miami turquoise Biscayne Bay, palms and modern skyline, bright tropical light.",
"Munich old town rooflines and twin domes of Frauenkirche, Alpine haze.",
"Milan rooftops and cathedral spires contrasted with modern skyline, spring.",
"Florence Arno and dome of Santa Maria del Fiore, golden light.",
"Lima oceanfront cliffs and urban skyline, coastal mist.",
"Santiago urban skyline below Andes, crisp morning.",
"Bogotá historic and modern city nestled below green Andean hills, cloudy sun.",
"Nairobi modern skyline behind acacias and city park, warm daylight.",
"Taipei skyline and Taipei 101 among misty green hills, spring morning.",
"Hanoi lake and historic roofs with modern buildings, warm humid haze.",
"Havana colorful historic waterfront and Malecón, sunset, no signage.",
"Reykjavík colorful roofs and Hallgrímskirkja silhouette, distant mountains, ordinary dusk, no aurora.",
"Tallinn medieval old town spires above stone walls, pale autumn morning."]
brief=pathlib.Path('docs/design-brief-art-4.md').read_text()
cities=re.findall(r'\| (\d+) \| ([^|]+?) \| wd:Q(\d+) \| ([A-Z]{2}) \|',brief)
assert len(cities)==len(city_scenes)==50
for (n,name,id,country),scene in zip(cities,city_scenes):
 rows.append(dict(batch='B1' if int(n)<=25 else 'B2',kind='named',id='wd:Q'+id,name=name,country=country,file=f'Art/places/wd_Q{id}.png',prompt=base+"Recognizable real city, original characteristic cityscape rather than a specific photograph; avoid copyrighted art or protected light shows, no aurora. "+scene))
assert len(rows)==103
for r in rows:
 f=pathlib.Path(r['file']);r['status']='existing_verified' if f.exists() else 'pending'
 if f.exists():
  b=f.read_bytes();assert struct.unpack('>II',b[16:24])==(1672,941);r['sha256']=hashlib.sha256(b).hexdigest()
p.write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n')
print('Created',len(rows),'entries; existing',sum(r['status']!='pending' for r in rows))
