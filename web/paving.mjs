// Decode the original, full-size textures off the game thread. Only send
// one image at a time, after the previous upload has been consumed.
const jobs=['Diffuse','Rough','nor_gl'].flatMap(name=>['asphalt_01','concrete_pavement'].map(kind=>({kind,name})))
self.onmessage=async()=>{
 while(jobs.length){
  const {kind,name}=jobs.shift()
  try{
   const r=await fetch('paving/'+kind+name+'.bin',{priority:'low'})
   if(!r.ok)throw Error(r.status)
   const img=await createImageBitmap(await r.blob(),{colorSpaceConversion:'none'})
   const {width,height}=img
   const ctx=new OffscreenCanvas(width,height).getContext('2d',{willReadFrequently:true})
   ctx.drawImage(img,0,0)
   img.close()
   const rgba=new Uint8Array(ctx.getImageData(0,0,width,height).data.buffer)
   // Pavement samples only the linear red channel of Rough. Transfer an
   // exact-size buffer so unused channels never enter WASM or GPU memory.
   const data=name==='Rough'?new Uint8Array(width*height):rgba
   if(data!==rgba)for(let i=0;i<data.length;i++)data[i]=rgba[i*4]
   postMessage({type:'paving',road:kind==='asphalt_01',width,height,name,data},[data.buffer])
   return
  }catch(e){console.warn('Paving texture unavailable',kind,name,e)}
 }
 self.close()
}
