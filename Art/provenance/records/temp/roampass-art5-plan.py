import pathlib,json,re,hashlib,struct
p=pathlib.Path('Art/art-round-5-plan.json')
if p.exists():print('Existing plan preserved');raise SystemExit
scenes=[
"Jakarta skyline, Monas monument at a distance, tree-lined Merdeka district and modern high rises, humid tropical dawn.",
"Ankara city viewed from its hilltop citadel district, red roofs climbing dry Anatolian hills, modern skyline, clear autumn afternoon.",
"Tehran skyline at foothills of snowy Alborz Mountains, Milad Tower visible in distance, plane trees and urban buildings, clear morning.",
"Bucharest architecture and broad boulevards with Palace of Parliament silhouette in distance, leafy autumn park and warm light.",
"Brasília modernist urban axis: abstract white cathedral crown, two Congress towers, broad green esplanade and strong Cerrado sky, no flags.",
"Manila Bay skyline and palm-lined waterfront with distant modern towers, soft humid sunset.",
"Baghdad along the Tigris, low warm stone buildings, palms and graceful bridges in calm golden light, no wartime imagery.",
"Dhaka city seen from tranquil Buriganga River, dense low-rise roofs, distant modern skyline and traditional boats, humid morning.",
"Riyadh modern skyline with recognizable Kingdom Centre silhouette, desert haze, sparse palm gardens and warm evening light.",
"Abu Dhabi coastal skyline across turquoise water, distinctive modern towers and landscaped Corniche, clear warm morning.",
"Doha West Bay skyline seen across the curved Corniche with traditional unbranded wooden boats, blue hour reflections.",
"Pretoria city skyline among flowering purple jacaranda trees, distant Union Buildings on hill, sunny spring morning, no flags.",
"Wellington harbor and hillside city, red cable car distant, green hills and sailboats in cool clear coastal afternoon.",
"Rabat historic Kasbah and Bou Regreg estuary, whitewashed walls and blue sea, palms in golden morning.",
"Algiers white hillside city and Mediterranean bay, terraces and historic architecture, clear gentle sunset.",
"Tunis rooftops and medina lanes with distant minarets, warm cream facades and olive trees, sunny morning.",
"Kabul peaceful city spread across a mountain valley, low stone and plaster buildings, distant Hindu Kush peaks, clear early morning, no war or flags.",
"Islamabad green tree-lined skyline below Margalla Hills, recognizable Faisal Mosque roof silhouette in distance, warm morning.",
"Kathmandu historic brick rooftops, pagoda silhouettes, distant hills and mountain haze, quiet sunrise.",
"Tashkent wide leafy avenues, pale modern and traditional architecture, tiled blue domes at a distance, warm spring light.",
"Astana skyline along Ishim River, distinctive Bayterek Tower and contemporary architecture, golden steppe evening.",
"Baku Caspian waterfront with Old City stone buildings and the Flame Towers silhouette behind, warm dusk.",
"Tbilisi colorful hillside houses and balconies above Kura River, Narikala fortress and bridge silhouettes, gold autumn light.",
"Yerevan pink tuff stone architecture, Cascade hillside and distant Mount Ararat, luminous morning.",
"Beirut waterfront and layered urban skyline with Mediterranean sea and distant mountains, calm golden light, intact peaceful city.",
"Damascus historic rooftops and quiet courtyards beneath Mount Qasioun, pale stone architecture, evening haze, intact peaceful city.",
"Amman pale limestone buildings cascading across hills, Citadel colonnade silhouette and flowering foreground, warm dusk.",
"Caracas valley skyline with green Ávila mountain backdrop and tropical trees, sunrise.",
"Montevideo historic and modern skyline along Río de la Plata waterfront, calm warm light and coastal grass.",
"Kinshasa skyline across broad Congo River, tropical greenery and warm haze, unbranded boats, afternoon.",
"Addis Ababa skyline among green highland hills, modern and historic low buildings, cool bright highland morning.",
"Abuja city skyline and distinctive Aso Rock backdrop, wide green avenues, low sun and subtropical vegetation.",
"Accra coastal cityscape with modern buildings and tropical greenery, Atlantic horizon, warm dusk.",
"Luanda bay and skyline along palm-lined waterfront, warm blue hour reflections.",
"Khartoum peaceful urban skyline near confluence of Blue and White Nile, palms and hazy warm light, no war imagery.",
"Kampala rolling green hills with city buildings and red roofs, tropical foliage, bright morning.",
"Pyongyang tranquil Taedong River waterfront and broad skyline with distinctive high rise silhouettes, quiet morning, no flags, portraits, propaganda or politics.",
"Ulaanbaatar skyline in broad valley below Mongolian hills, clear steppe autumn light, ordinary sky.",
"Belgrade confluence of Danube and Sava, old fortress on green hill and city skyline, golden afternoon.",
"Sofia skyline with distant Alexander Nevsky Cathedral dome and Vitosha mountain, clear spring light.",
"Zagreb historic red rooftops and cathedral spires in the old town, soft autumn afternoon.",
"Bratislava castle above Danube and historic town skyline, spring trees, soft golden evening.",
"Ljubljana riverfront old town with hilltop castle and bridges, green trees, bright spring morning.",
"Riga Daugava river waterfront, distinctive old town spires and Art Nouveau rooflines, late summer sun.",
"Vilnius old town rooftops and Gediminas Tower hill, green river valley, clear autumn dusk.",
"Minsk skyline along Svislach River with pale modernist and historic buildings, tree-lined park, ordinary winter twilight, no aurora.",
"Bern historic sandstone old town and Aare River bend, distinctive cathedral spire, hills and distant Alps, spring light.",
"Tirana colorful urban district and skyline with distant Dajti mountain, warm sunny morning.",
"Vatican City, distant St Peter's dome and recognizable square from a pleasant elevated viewpoint, peaceful golden light, no close-up sacred imagery or people.",
"Monaco harbor framed by steep Mediterranean hills, terraced pastel buildings and yachts with no markings, morning haze.",
"Delhi old and new city rooflines, broad tree-lined avenue and distant Mughal sandstone architecture, hazy spring morning, distinct from New Delhi India Gate postcard.",
"Kolkata Hooghly River, iconic Howrah Bridge silhouette and dense historic buildings, sunrise with river boats.",
"Karachi waterfront and urban skyline, distinctive Mazar-e-Quaid distant white silhouette, palms and coastal haze.",
"Lagos Lagoon and modern skyline, broad bridges and tropical palms, warm evening.",
"Ho Chi Minh City Saigon River and recognizable modern skyline with historic rooflines, tropical dusk.",
"Hamburg harbor and Speicherstadt brick warehouses, distant Elbphilharmonie silhouette, cool evening.",
"Frankfurt skyline across the Main with historic waterfront and modern skyscrapers, spring morning.",
"Atlanta skyline above lush tree canopy, recognizable modern tower silhouettes, warm golden light.",
"Naples Bay city skyline, dense pastel buildings and Mount Vesuvius silhouette, bright Mediterranean morning.",
"Geneva waterfront and recognizable Jet d'Eau, old city buildings with Alpine backdrop, clean spring light.",
"Curitiba skyline framed by green botanical garden and distinctive glasshouse silhouette, bright morning.",
"Valparaíso colorful houses climbing steep hills overlooking Pacific harbor, warm evening.",
"Macau historic district rooftops with modern skyline and Macau Tower across water, golden haze, no signs or branded casino buildings.",
"Skopje Vardar River with Stone Bridge and old fortress silhouette, surrounding hills, warm dusk.",
"Sarajevo valley town and Miljacka River, historic rooftops beneath wooded hills, autumn afternoon.",
"Podgorica city along Morača River with recognizable Millennium Bridge and mountains, green spring morning.",
"Chișinău leafy boulevards and quiet old civic architecture, distant city rooftops, warm autumn morning.",
"Nicosia walled old town and layered urban rooflines, palms and distant mountains, warm afternoon, no flags or political markers.",
"Vaduz hillside castle above a small town in Alpine Rhine valley, lush meadow, clear spring morning.",
"Andorra la Vella mountain valley town, stone-and-slate buildings and distant Pyrenean peaks, golden light.",
"Tripoli Mediterranean waterfront and old medina skyline, warm cream stone and palms, intact peaceful city, golden dusk.",
"Ashgabat skyline of white marble buildings, fountains and distant dry Kopet Dag mountains, bright desert morning, no politics or emblems.",
"Bishkek leafy broad streets, low skyline and towering Ala-Too mountains, clear morning.",
"London Heathrow Airport recognizable modern Terminal 5 vast curved glass and steel roof, seen from forecourt at golden hour, anonymous unbranded aircraft distant.",
"John F. Kennedy International Airport recognizable sweeping white TWA Flight Center-inspired terminal architecture from a freely composed wide foreground viewpoint, blue hour, unbranded vehicles and aircraft.",
"Dubai International Airport expansive modern concourse with sweeping glass roof, palm-lined forecourt and anonymous aircraft, golden desert haze.",
"Singapore Changi Airport recognizable nature-rich Jewel glass dome and greenery seen through spacious terminal foreground, warm morning, no logos or branded signs.",
"Hong Kong International Airport Chek Lap Kok terminal distinctive long glazed roof with mountains and sea beyond, apron at blue hour, unbranded aircraft.",
"Amsterdam Schiphol Airport recognizable broad low modern glazed terminal and control tower, low Dutch horizon, golden hour, unbranded aircraft.",
"Paris-Charles de Gaulle Airport characteristic rounded Terminal 1 concrete-and-glass silhouette and elevated forms, apron at dusk, plain anonymous jets.",
"Tokyo International Airport Haneda modern glazed terminal with Tokyo Bay backdrop, gentle dawn, anonymous aircraft.",
"Munich Airport characteristic spacious glazed terminal and airy roof canopy, forecourt with Alpine-light haze, golden hour, plain aircraft.",
"Istanbul Airport modern sweeping terminal roof and glass facade, spacious apron at sunset, unbranded aircraft.",
"Incheon International Airport expansive signature curved glazed terminal roof, coastal setting, early blue hour and plain aircraft.",
"Beijing Daxing International Airport recognizable broad starfish-shaped terminal with sculptural flowing roof, forecourt at sunset, no logos or branded aircraft."
]
s=pathlib.Path('docs/design-brief-art-5.md').read_text();cities=re.findall(r'\| (\d+) \| ([^|]+?) \| wd:Q(\d+) \| ([A-Z]{2}) \|',s)
assert len(cities)==len(scenes)==85
catalog={x['id']:x for x in json.load(open('Roampass/Resources/catalog.json'))['places']}
a=[]
for (n,name,id,cc),scene in zip(cities,scenes):
 n=int(n);batch='C1' if n<=25 else 'C2' if n<=50 else 'K' if n<=63 else 'C3' if n<=73 else 'A'
 file=f'Art/places/wd_Q{id}.png';f=pathlib.Path(file)
 assert catalog['wd:Q'+id]['name']==name
 prompt="Use case: stylized-concept. Asset type: original Roampass painterly travel postcard illustration. Wide 16:9 landscape, 1672 x 941 pixels, opaque full-bleed. Detailed, restrained gouache/oil brushwork, atmospheric layers, elegant natural palette, clear focal scene, like a classic hand-painted travel postcard but original composition, not a real photograph or copy of any identifiable illustration. "+scene+" Real recognizable character, freely composed, no copied artwork, flags, logos, government or official emblems, UNESCO symbols, readable text, signage, lettering, borders, graphic overlays, watermark, or aurora. "
 if batch=='A':prompt+="Architecture is the focal point, not aircraft branding. No airline liveries, aircraft registration, readable signs, logos, or distinctive real aircraft markings. No operational details."
 r=dict(number=n,batch=batch,kind='named',id='wd:Q'+id,name=name,country=cc,file=file,prompt=prompt,status='existing_verified' if f.exists() else 'pending')
 if f.exists():
  b=f.read_bytes(); assert struct.unpack('>II',b[16:24])==(1672,941);r['sha256']=hashlib.sha256(b).hexdigest()
 a.append(r)
p.write_text(json.dumps(a,indent=2,ensure_ascii=False)+'\n')
print(len(a),'entries,',sum(x['status']!='pending' for x in a),'existing')
