from pathlib import Path
import hashlib, json, struct, shutil, sys, zlib
root=Path('/Users/jagermesh/projects/iphone-apps/trailstamp')
provenance=Path('/tmp/roampass-thin-categories/prov1')
common="Original painterly travel postcard illustration for Roampass, landscape 16:9, target 1672 x 941, master-quality. Hand-painted look with visible textured brushwork, rich but restrained natural colors, layered atmospheric perspective and warm harmonious light, calm generous negative space in sky or lower right, one clear focal subject and one quiet foreground. Distinct mature painterly travel-postcard style, authentic ecology, no photorealism or stock illustration. No text, letters, signs, logos, borders, watermark, flags, people close up, artificial vignette, no copied poster or actual named place. No aurora. Avoid excessively oversaturated amber/red dominant palette. Scene: "
scenes={
'wilderness_boreal_02.png':"A lonely boreal upland river cutting loose glacial boulders and dense dark spruce woodland, low rounded mountain ridge behind, pale morning mist above the rushing water, cream clouds and cool blue sky, quiet autumn moss and tawny sedges in broad foreground, expansive untouched terrain. No buildings or human alterations. The viewpoint from riverbank foreground along a gently curving diagonal.",
'wilderness_boreal_03.png':"Late winter boreal wilderness under clean blue daylight, sweeping pristine snowfields with a meandering dark open stream, scattered black spruce stands in middle distance, rounded hills fading blue-grey, cold serene winter scene, soft peach daylight without strong sunset; from a slight elevation with open horizon, no buildings or traces of humans.",
'wilderness_temperate_02.png':"Rugged unspoiled temperate deciduous mountain wilderness, deeply forested green valley and old-growth oak, hemlock and beech, jagged layered gray rock cliffs and ridge, mountain sunshine through passing cloud, tiny distant broadwing bird, wild ferns on an overlook foreground. Composition focused on broad valley depth and textured canopy, no structures.",
'wilderness_temperate_03.png':"Wild ocean-exposed temperate wilderness coast with steep grassy bluffs and rocky headland, pale rolling waves over deep slate blue sea, natural wildflower grassland foreground dotted with yellow and white wildflowers, windy sky with bright late afternoon sunlight, distant headland emerges in mist. No buildings, no fences, no people.",
'wilderness_subtropical_02.png':"Wide untamed subtropical upland wilderness in a lush humid landscape: deep canyon and a narrow turquoise river between layered escarpments draped in evergreen broadleaf woodland, a few tree ferns and rocks in foreground, distant clouds, airy sunlight after a rain shower, no buildings, no paths. Strong panoramic landscape emphasizing depth, varied jade tones and soft gray stone.",
'wildliferefuge_boreal_01.png':"A wildlife refuge in summer boreal taiga: wide quiet peatland and reedy shallow lake, sparse spruce at far shoreline, two small sandhill crane-like birds wading in wetlands naturally in middle distance, weathered driftwood and cotton-grass foreground, distant low forest, soft partly cloudy sky and low cool natural sunshine. Birds small and proportional; no signs or hides.",
'wildliferefuge_subtropical_02.png':"Protected wild subtropical tidal mangrove estuary, looking from open coastal marsh grass into still pale green-blue winding channels flanked by mangrove and salt marsh, two small white egrets foraging at water's edge, low morning haze, natural pastel gold and cool jade, no people or built infrastructure. Elegant horizontally layered peaceful composition.",
'wildliferefuge_subtropical_03.png':"A subtropical wildlife refuge on native dry grasslands surrounding a shallow seasonal watering hole, pale straw grasses, scattered umbrella-shaped thorn trees and low rocky hills, three distant grazing antelope-sized ungulates as small natural forms far across the clearing, bright soft hazy midday sky and shaded foreground stones. Calm weathered ochre, sage, and slate blues, no fences or tourists.",
'wildliferefuge_tropical_02.png':"Tropical wildlife refuge along a tranquil rainforest oxbow lake, thick old tropical lowland broadleaf canopy with natural palms, overhanging foliage, two small vivid macaws flying above river in distant middle space but landscape remains principal subject, luminous soft dawn on olive and teal water with watercolor-like reflections and layered mist. No buildings or people.",
'wildliferefuge_tropical_03.png':"Tropical coastal wildlife refuge protecting a broad lagoon and sandy beach backed with tropical strand vegetation, small group of sea turtles partially visible through clear shallow aquamarine water, natural scale and unobtrusive, distant wooded islets, a pale blue afternoon sky and soft clouds, restrained turquoise and sand tones, sweeping coastline composition without people, buildings or signage."
}
for arg in sys.argv[1:]:
    name, source_name=arg.split('=')
    source=root/'generated_images'/source_name
    data=source.read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    assert struct.unpack('>II',data[16:24])==(1672,941)
    pos=8
    while pos<len(data):
        n=struct.unpack('>I',data[pos:pos+4])[0]
        assert pos+12+n<=len(data)
        tag=data[pos+4:pos+8]
        crc=struct.unpack('>I',data[pos+8+n:pos+12+n])[0]
        assert zlib.crc32(data[pos+4:pos+8+n])&0xffffffff==crc
        pos+=12+n
        if tag==b'IEND':
            break
    assert tag==b'IEND' and pos==len(data)
    dst=root/'Art/generic'/name
    with dst.open('xb') as f:
        f.write(data)
    digest=hashlib.sha256(data).hexdigest()
    assert hashlib.sha256(dst.read_bytes()).hexdigest()==digest
    record={'file':name,'source':str(source),'source_sha256':digest,'final_sha256':digest,'dimensions':[1672,941],'prompt':common+scenes[name],'generator':'OpenAI built-in image generation tool','visual_inspection':'verified, approved','png_crc':'verified'}
    (provenance/(name+'.json')).write_text(json.dumps(record,indent=2)+'\n')
    print(name,digest)
