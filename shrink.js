// Reduz a imagem antes do envio (lado maior até `max` px, JPEG). HEIC/HEIF (iPhone) é convertido antes.
const isHeic=f=>/hei[cf]/i.test(f.type)||/\.hei[cf]$/i.test(f.name||'');
function heicToJpeg(file){
  const go=()=>window.heic2any({blob:file,toType:'image/jpeg',quality:.9}).then(b=>Array.isArray(b)?b[0]:b);
  if(window.heic2any)return go();
  return new Promise((ok,no)=>{const s=document.createElement('script');s.src='https://cdn.jsdelivr.net/npm/heic2any@0.0.4/dist/heic2any.min.js';s.onload=()=>go().then(ok,no);s.onerror=()=>no(new Error('Não foi possível ler a foto HEIC. Envie em JPG ou PNG.'));document.head.appendChild(s)});
}
window.shrink=async function(file,max=900){
  if(isHeic(file)){try{file=await heicToJpeg(file)}catch(e){throw new Error('Não foi possível ler a foto HEIC. Envie em JPG ou PNG.')}}
  return new Promise((ok,no)=>{
    const im=new Image();
    im.onload=()=>{
      const r=Math.min(1,max/Math.max(im.width,im.height)),c=document.createElement('canvas');
      c.width=Math.round(im.width*r);c.height=Math.round(im.height*r);
      const g=c.getContext('2d');g.fillStyle='#fff';g.fillRect(0,0,c.width,c.height);g.drawImage(im,0,0,c.width,c.height);
      c.toBlob(b=>b?ok(b):no(new Error('Não foi possível converter a imagem.')),'image/jpeg',.86);
    };
    im.onerror=()=>no(new Error('Formato de foto não aceito. Envie a foto em JPG, PNG ou HEIC.'));
    im.src=URL.createObjectURL(file);
  });
};
