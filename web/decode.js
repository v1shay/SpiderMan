let pending=Promise.resolve()
const decoding39=new Map()
onmessage=({data:{token39,parts,cancel39,level}})=>{
 if(cancel39!==undefined){decoding39.get(cancel39)?.abort();return}
 const [id,key,length,...sizes]=parts
 const ctrl=new AbortController()
 const signal=ctrl.signal
 decoding39.set(token39,ctrl)
 // The serial decoder queue must never wait on optional geometry.
 let indices=null
 if(level)fetch(level,{priority:'low',signal}).then(r=>r.ok?r.arrayBuffer():null)
    .then(bytes=>{indices=bytes}).catch(()=>{})
 const packet=fetch(key===null?'models/'+id+'.res':(key.startsWith('paint41-')?'':'data/')+key+'.bin',{priority:'low',signal}).then(r=>r.ok?r.arrayBuffer():null).catch(()=>null)
 pending=pending.then(async()=>{
  const buffer=await packet
  if(signal.aborted)return
  if(!buffer)throw Error()
  if(key===null){
   const image=await createImageBitmap(new Blob([buffer],{type:'image/webp'}))
   if(image.width!==512||image.height!==512){image.close();throw Error()}
   const ctx=new OffscreenCanvas(512,512).getContext('2d',{willReadFrequently:true})
   ctx.drawImage(image,0,0)
   image.close()
   const data=mipChain(new Uint8Array(ctx.getImageData(0,0,512,512).data.buffer),512,512)
   if(!signal.aborted)postMessage({id,token39,type:'facade',data},[data.buffer])
   return
  }
  const paints=[],transfer=[buffer]
  let off=length
  for(const size of sizes){
   if(size<0){
    const index=-size-1
    if(!paints[index]?.rgba)throw Error('Invalid paint reference')
    paints.push({reuse:index})
    continue
   }
   if(signal.aborted)return
   const image=await createImageBitmap(new Blob([new Uint8Array(buffer,off,size)],{type:'image/webp'}))
   off+=size
   const {width,height}=image
   const ctx=new OffscreenCanvas(width,height).getContext('2d',{willReadFrequently:true})
   ctx.drawImage(image,0,0)
   image.close()
   const rgba=mipChain(new Uint8Array(ctx.getImageData(0,0,width,height).data.buffer),width,height)
   paints.push({width,height,rgba,size})
   transfer.push(rgba.buffer)
  }
  if(off!==buffer.byteLength)throw Error()
  if(indices)transfer.push(indices)
  if(!signal.aborted)postMessage({id,token39,type:'painted',levels:indices?new Uint8Array(indices):null,data:new Uint8Array(buffer,0,length),paints},transfer)
 }).catch(()=>{if(!signal.aborted)postMessage({id,token39,type:'retry'})}).finally(()=>{ctrl.abort();decoding39.delete(token39)})
}

// Pack successive RGBA8 levels in Godot Image order on the decoder worker.
// Reuse the browser's unpacked base level for non-power-of-two art.
function mipChain(base,w,h) {
  if ((w & (w-1)) || (h & (h-1)) || (w===1 && h===1)) return base
  let size=base.length
  for(let x=w,y=h;x>1||y>1;){
    x=Math.max(x>>1,1); y=Math.max(y>>1,1); size+=4*x*y
  }
  const bytes=new Uint8Array(size)
  bytes.set(base)
  let source=0, dest=base.length
  while(w>1||h>1){
    const next=dest, row=w*4, dy=h>1?row:0, dx=w>1?4:0
    for(let y=0;y<h;y+=2){
      for(let x=0;x<w;x+=2){
        let a=source+y*row+4*x
        for(let c=0;c<4;c++,a++)
          bytes[dest++]=(bytes[a]+bytes[a+dx]+bytes[a+dy]+bytes[a+dx+dy]+2)>>2
      }
    }
    source=next; w=Math.max(1,w>>1); h=Math.max(1,h>>1)
  }
  return bytes
}
