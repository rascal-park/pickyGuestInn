/* One logical pixel grid for character rendering. Raw generated sheets stay intact. */
const GUEST_PIXEL_STYLE = (() => {
  const baseHeight = {hunt:40,guide:42,giant:53,bard:41,dragon:30,rabbit:39};
  const rimColor = '#584039';
  const worldZoom = 2;
  const samplesPerPixel = 2;
  const memo = new WeakMap();
  const neighbors = [[-1,0],[1,0],[0,-1],[0,1]];

  function canvas(width,height) {
    const layer=document.createElement('canvas');
    layer.width=width;layer.height=height;
    return layer;
  }

  function dimensions(sheet,key,frame) {
    const ratio=baseHeight[key]/sheet.poses[0].crop[3];
    return {
      width:Math.max(1,Math.round(frame.crop[2]*ratio)),
      height:Math.max(1,Math.round(frame.crop[3]*ratio)),
      anchor:Math.round(frame.anchor*ratio)
    };
  }

  function cel(sheet,key,index) {
    if (!sheet.image.complete || !sheet.image.naturalWidth) return null;
    let poses=memo.get(sheet);
    if (!poses) { poses=new Map();memo.set(sheet,poses); }
    const cacheKey=key+':'+index;
    if (poses.has(cacheKey)) return poses.get(cacheKey);

    const frame=sheet.poses[index], d=dimensions(sheet,key,frame);
    const w=d.width*samplesPerPixel+4,h=d.height*samplesPerPixel+4;
    const source=canvas(w,h), src=source.getContext('2d');
    // Reduce the large source with area-like filtering before pixel presentation.
    // Two samples per layout pixel keep small eyes and facial highlights distinct.
    src.imageSmoothingEnabled=true;
    src.imageSmoothingQuality='high';
    src.drawImage(sheet.image,...frame.crop,2,2,d.width*samplesPerPixel,d.height*samplesPerPixel);

    // Shade one sample inside the perimeter. This keeps heavy borders out of faces.
    const core=canvas(w,h), inside=core.getContext('2d');
    inside.drawImage(source,0,0);
    inside.globalCompositeOperation='destination-in';
    for (const [dx,dy] of neighbors) inside.drawImage(source,dx,dy);

    const border=canvas(w,h), edge=border.getContext('2d');
    edge.drawImage(source,0,0);
    edge.globalCompositeOperation='destination-out';
    edge.drawImage(core,0,0);
    edge.globalCompositeOperation='source-in';
    edge.fillStyle=rimColor;edge.fillRect(0,0,w,h);

    src.globalAlpha=.50;
    src.drawImage(border,0,0);
    const result={image:source,...d};
    poses.set(cacheKey,result);
    return result;
  }

  function draw(ctx,sheet,key,index,x,y,zoom=worldZoom,flip=false) {
    const c=cel(sheet,key,index);
    if (!c) return false;
    ctx.save();
    ctx.translate(Math.round(x),Math.round(y));
    if(flip)ctx.scale(-1,1);
    ctx.imageSmoothingEnabled=false;
    const sampleScale=zoom/samplesPerPixel;
    ctx.drawImage(c.image,-c.anchor*zoom-2*sampleScale,-c.height*zoom-2*sampleScale,c.image.width*sampleScale,c.image.height*sampleScale);
    ctx.restore();
    return true;
  }

  function point(sheet,key,index,x,y,zoom=worldZoom,flip=false) {
    const frame=sheet.poses[index];
    if(!frame.point)return null;
    const d=dimensions(sheet,key,frame);
    return {
      x:Math.round(x)+(frame.point[0]/frame.crop[2]*d.width-d.anchor)*zoom*(flip?-1:1),
      y:Math.round(y)+(frame.point[1]/frame.crop[3]*d.height-d.height)*zoom
    };
  }

  return { baseHeight, worldZoom, rimColor, draw, point };
})();
