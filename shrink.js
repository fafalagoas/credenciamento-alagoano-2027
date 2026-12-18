// Reduz a imagem antes do envio (lado maior até `max` px, JPEG).
window.shrink=function(file,max=900){
  return new Promise((ok,no)=>{
    const im=new Image();
    im.onload=()=>{
      const r=Math.min(1,max/Math.max(im.width,im.height)),c=document.createElement('canvas');
      c.width=Math.round(im.width*r);c.height=Math.round(im.height*r);
      const g=c.getContext('2d');g.fillStyle='#fff';g.fillRect(0,0,c.width,c.height);g.drawImage(im,0,0,c.width,c.height);
      c.toBlob(b=>b?ok(b):no(new Error('Não foi possível converter a imagem.')),'image/jpeg',.86);
    };
    im.onerror=()=>no(new Error('Formato de foto não aceito (ex.: HEIC do iPhone). Envie a foto em JPG ou PNG — um print da foto também funciona.'));
    im.src=URL.createObjectURL(file);
  });
};
