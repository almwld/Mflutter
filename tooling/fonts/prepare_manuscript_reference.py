#!/usr/bin/env python3
"""Fetch and prepare research crops from the David Collection early-Kufic folio.

Commons is preferred; Flickr mirrors are used when Commons rate-limits. This
creates line crops only, not identified glyphs or production font outlines.
"""
from __future__ import annotations
import argparse, hashlib, io, json, time, urllib.parse, urllib.request
from pathlib import Path
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

PRIMARY = "Parchment leaf from a copy of the Quran written in early Kufic script, Syria, early 8th century, ufa in AH 75 (695), The David Collection, Copenhagen (35599513863).jpg"
ALTERNATE = "Parchment leaf from a copy of the Quran written in early Kufic script, Syria, early 8th century, ufa in AH 75 (694), The David Collection, Copenhagen (36239419192).jpg"
COMMONS_API = "https://commons.wikimedia.org/w/api.php"
PRIMARY_SHA1 = "849f734baf0cd70f1998ffcf7b0081d0df85383f"
USER_AGENT = "MudabbirOld-Manuscript-Research/2.2 (GitHub Actions; educational font research)"
ATTRIBUTION = "Photograph by Richard Mortel; David Collection accession 26/2003; CC BY 2.0. Cropped/processed for research."

def fetch(url: str) -> bytes:
    req=urllib.request.Request(url,headers={"User-Agent":USER_AGENT,"Accept":"image/jpeg,*/*"})
    with urllib.request.urlopen(req,timeout=120) as response:
        return response.read()

def resolve_original(title: str) -> str:
    query=urllib.parse.urlencode({"action":"query","format":"json","formatversion":"2","titles":"File:"+title,"prop":"imageinfo","iiprop":"url"})
    data=json.loads(fetch(COMMONS_API+"?"+query))
    pages=data.get("query",{}).get("pages",[])
    if not pages or "imageinfo" not in pages[0]:
        raise RuntimeError("Commons API returned no original URL")
    return pages[0]["imageinfo"][0]["url"]

def download_source(destination: Path):
    sources=[
      (PRIMARY,PRIMARY_SHA1,(4000,3923),[
        "https://images.weserv.nl/?url=upload.wikimedia.org%2Fwikipedia%2Fcommons%2F4%2F48%2FParchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script%252C_Syria%252C_early_8th_century%252C_ufa_in_AH_75_%2528695%2529%252C_The_David_Collection%252C_Copenhagen_%252835599513863%2529.jpg",\n        "https://live.staticflickr.com/4354/35599513863_2d51c5ba36_o.jpg",\n        "https://live.staticflickr.com/4354/35599513863_2d51c5ba36_k.jpg",
        "https://live.staticflickr.com/4354/35599513863_2d51c5ba36_h.jpg",
        "https://live.staticflickr.com/4354/35599513863_2d51c5ba36_b.jpg"]),
      (ALTERNATE,None,(5998,3998),[
        "https://images.weserv.nl/?url=upload.wikimedia.org%2Fwikipedia%2Fcommons%2F4%2F49%2FParchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script%252C_Syria%252C_early_8th_century%252C_ufa_in_AH_75_%2528694%2529%252C_The_David_Collection%252C_Copenhagen_%252836239419192%2529.jpg",\n        "https://live.staticflickr.com/4387/36239419192_b888ee0f44_o.jpg",\n        "https://live.staticflickr.com/4387/36239419192_b888ee0f44_k.jpg",
        "https://live.staticflickr.com/4387/36239419192_b888ee0f44_h.jpg",
        "https://live.staticflickr.com/4387/36239419192_b888ee0f44_b.jpg"])
    ]
    errors=[]
    for title,expected_sha,expected_size,mirrors in sources:
        routes=[]
        try: routes.append(("Wikimedia Commons",resolve_original(title),True))
        except Exception as exc: errors.append(f"{title}: Commons resolver: {exc}")
        routes.extend(("Flickr mirror",u,False) for u in mirrors)
        for label,url,is_original in routes:
            for attempt in range(2):
                try:
                    payload=fetch(url)
                    if not payload.startswith(bytes.fromhex("ffd8ff")): raise RuntimeError("not JPEG")
                    digest=hashlib.sha1(payload).hexdigest()
                    with Image.open(io.BytesIO(payload)) as im: size=im.size
                    if is_original and expected_sha and digest!=expected_sha: raise RuntimeError("SHA-1 mismatch "+digest)
                    if is_original and size!=expected_size: raise RuntimeError(f"unexpected original dimensions {size}")
                    if not is_original and (size[0]<1600 or size[1]<1200): raise RuntimeError(f"mirror too small {size}")
                    destination.parent.mkdir(parents=True,exist_ok=True)
                    destination.write_bytes(payload)
                    print(f"Downloaded via {label}: {size[0]}x{size[1]}, {len(payload)} bytes, SHA1 {digest}, URL {url}")
                    return title,url,digest,size,label
                except Exception as exc:
                    errors.append(f"{label} {url} attempt {attempt+1}: {exc}")
                    time.sleep(2**attempt)
    raise RuntimeError("All manuscript image routes failed:\\n"+"\\n".join(errors))

def detect_lines(image):
    arr=np.asarray(ImageOps.grayscale(image),dtype=np.uint8)
    density=(arr<112).mean(axis=1)
    active=np.convolve(density,np.ones(13)/13,mode="same")>0.010
    bands=[]; start=None
    for y,flag in enumerate(active):
        if flag and start is None: start=y
        elif not flag and start is not None:
            if y-start>=16: bands.append((start,y))
            start=None
    if start is not None and len(active)-start>=16: bands.append((start,len(active)))
    merged=[]
    for a,b in bands:
        if merged and a-merged[-1][1]<22: merged[-1][1]=b
        else: merged.append([a,b])
    return [(a,b) for a,b in merged if b-a>=22]

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--output",default="tooling/fonts/reference_work/david_early_kufic")
    parser.add_argument("--source",default="tooling/fonts/reference_work/david_folio.jpg")
    args=parser.parse_args()
    output,source=Path(args.output),Path(args.source)
    title,url,digest,size,route=download_source(source)
    original=Image.open(source).convert("RGB")
    width,height=original.size
    box=(round(width*.105),round(height*.055),round(width*.895),round(height*.865))
    writing=original.crop(box)
    output.parent.mkdir(parents=True,exist_ok=True)
    writing.save(output.with_suffix(".writing-area.png"))
    scale=min(1.0,2400/writing.width)
    working=writing.resize((round(writing.width*scale),round(writing.height*scale)),Image.Resampling.LANCZOS) if scale<1 else writing.copy()
    gray=ImageOps.grayscale(working)
    gray=ImageEnhance.Contrast(gray).enhance(1.35).filter(ImageFilter.MedianFilter(size=3))
    output.mkdir(parents=True,exist_ok=True)
    records=[]
    for n,(top,bottom) in enumerate(detect_lines(gray),1):
        pad=max(8,round((bottom-top)*.14))
        y0,y1=max(0,top-pad),min(gray.height,bottom+pad)
        name=f"line-{n:02d}.png"
        gray.crop((0,y0,gray.width,y1)).save(output/name)
        records.append({"line":n,"crop":name,"y_start":y0,"y_end":y1,"height":y1-y0,"review_required":True})
    page="https://commons.wikimedia.org/wiki/File:"+urllib.parse.quote(title.replace(" ","_"),safe="(),_-'")
    manifest={
      "source_page":page,"downloaded_from":url,"download_route":route,"source_file":title,
      "source_sha1":digest,"attribution":ATTRIBUTION,"license":"CC BY 2.0",
      "license_url":"https://creativecommons.org/licenses/by/2.0/",
      "folio":"David Collection, Copenhagen, accession 26/2003",
      "date":"first half of 8th century CE","photographer":"Richard Mortel",
      "downloaded_dimensions":[width,height],"writing_area_box":list(box),
      "line_count_detected":len(records),"line_crops":records,
      "warning":"Automated line crops only: not glyph segmentation, letter identification, or font outlines. Manual expert review and tracing remain required."
    }
    (output/"manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\\n",encoding="utf-8")
    print(f"Prepared {len(records)} review crops from {title} via {route}")

if __name__=="__main__": main()
