import hashlib,json,shutil,struct,subprocess,sys,zlib
from pathlib import Path
root=Path('/tmp/roampass-norway-art/west')
brief="Original independent hand-painted Roampass travel postcard, 1672×941 pixels, landscape 16:9, opaque full bleed. Read as painterly oil and gouache with plainly visible, varied brush texture; calm, clear palette with cool water/sky and restrained warm reflections, soft atmospheric depth. Distinct real Norwegian urban geography, accurate architectural silhouette as described, artistic interpretation from a plausible original viewing angle. No text, lettering, advertising, logo, flag, watermark, border, movie references or replication of a particular photograph/poster. "
prompts={
"Q25804":("Trondheim, Norway. Low diagonal view from the edge of the Nidelva near Gamle Bybro toward distinctive narrow timber wharf warehouses standing on pilings. Weathered red, buff ochre, indigo roofs and off-white facades, broken reflections in river. One modest recognizable carved red wooden gateway of Gamle Bybro off-center at left, bridge over Nidelva shown naturally, soft summer morning sunlight filtered through cloud, quiet open slate blue sky. Do not make the bridge long or monumental. Main subject is the compact river city and warehouses, not a castle.","https://visittrondheim.no/en/activities-attractions/sightseeing/old-town-bridge/"),
"Q26793":("Bergen, Norway, historic Bryggen wharf across Vågen harbour. A distinctive close row of slender steep gabled timber Hanseatic facades, each painted worn claret, warm ochre or cream, receding obliquely along the quay across the water. Dark hilly city rising gently toward green forested Fløyen. Broken reflections under clearing coastal cloud after light rain; familiar Bryggen front silhouette without readable modern shopfronts. Small moored understated wooden boat as a gentle foreground anchor.","https://whc.unesco.org/en/list/59"),
"Q2699921":("Arendal, Southern Norway. View into the modest sheltered Pollen harbor basin from a slightly raised waterside position. Compact Sørlandet white and warm pastel clapboard quayside houses with darker roofs, stepped town behind them; the distinctive slender pointed spire and red brick mass of Trinity Church higher on the slope in the distance. A few little leisure boats in deep teal water, bright cool late-spring cloud and mellow light, waterfront at intimate human scale, no alpine peaks, no urban high-rise.","https://www.visitnorway.com/listings/pollen-in-arendal/3723/"),
"Q7606901":("Steinkjer in Trøndelag, Norway, not a steep mountainous fishing village. Low elevated view over the calm broad Steinkjerelva where it passes low-rise postwar low-pitched town blocks toward the inner fjord; broad grass banks, low ordinary bridge across river, gentle forested slopes and soft farmland beyond. The modest light-toned Steinkjer church mass and its very slender square freestanding belfry in unobtrusive middle distance, no drawn emblem details. Soft early autumn light and blue-gray reflections with ochre grass.","https://snl.no/Steinkjer"),
"Q10587563":("Molde, Norway, panoramic view from a high pine-covered slope near Varden. Distinct tiered layers of modest white and muted ochre shoreline town blocks clustered below, open slate-blue Romsdalsfjord with a scattering of low dark islands, long layered serrated Romsdal mountain ridgelines and lingering old snow patches across the water, atmospheric clouds and balanced quiet late-afternoon summer sunlight. Town clearly visible and integral, no fairy-tale exaggerated mountains or super-tall towers.","https://www.molde.kommune.no/kultur-idrett-og-fritid/fritid/jakt-fiske-og-friluftsliv/turtips/varden/"),
"Q26772333":("Gamle Stavanger, Norway. Quiet street-level look down a narrow curving cobbled pedestrian lane among compact two-storey traditional white-painted timber cottages, pitched black roofs, worn muted green and slate doors, small tidy window boxes; modest glimpse of Vågen harbour at the bottom of the lane, distant blue sea and cloud. Warm side light on white wood and cool shadow, no crowds or distant alpine peaks. Distinguish from Bergen's colorful Hanseatic wharf and Trondheim's river warehouses.","https://www.edgeofnorway.com/en/articles/gamle-stavanger"),
}
qid, src=sys.argv[1:]
src=Path(src).resolve()
target=Path(f'Art/places/wd_{qid}.png')
data=src.read_bytes()
assert data.startswith(b'\x89PNG\r\n\x1a\n')
source_dimensions=struct.unpack_from('>II',data,16)
if source_dimensions!=(1672,941):
 assert abs(source_dimensions[0]-1672)<=2 and abs(source_dimensions[1]-941)<=2,source_dimensions
 adjusted=root/f'{qid}-normalized.png'
 subprocess.run(['sips','--resampleHeightWidth','941','1672',str(src),'--out',str(adjusted)],check=True,capture_output=True)
 data=adjusted.read_bytes()
assert struct.unpack_from('>II',data,16)==(1672,941)
off=8
while off<len(data):
 l=int.from_bytes(data[off:off+4],'big')
 assert zlib.crc32(data[off+4:off+8+l])==int.from_bytes(data[off+8+l:off+12+l],'big')
 off+=12+l
assert off==len(data) and data[off-8:off-4]==b'IEND'
with target.open('xb') as f: f.write(data)
prompt, reference=prompts[qid]
(root/(qid+'.json')).write_text(json.dumps({'id':'wd:'+qid,'file':str(target),'path':str(src),'prompt':brief+prompt,'reference':reference,'size':[1672,941],'original_size':source_dimensions,'sha256':hashlib.sha256(data).hexdigest()},ensure_ascii=False,indent=2)+'\n')
print(target, source_dimensions)
