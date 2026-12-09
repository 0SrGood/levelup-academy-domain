import{Ct as e,E as t,Nn as n,Pn as r,T as i,cn as a}from"./three.module-SQHQbh-C.js";var o=class{parse(o){let s=``,c=0,l=0,u=0,d=new r,f=new i,p=new r,m=new n,h=[];function g(t){let n=0,r=0,i=0,a=t.geometry,o=new e,f=a.getAttribute(`position`),g=a.getAttribute(`normal`),_=a.getAttribute(`uv`),v=a.getIndex();if(s+=`o `+t.name+`
`,t.material&&t.material.name&&(s+=`usemtl `+t.material.name+`
`),f!==void 0)for(let e=0,r=f.count;e<r;e++,n++)d.fromBufferAttribute(f,e),d.applyMatrix4(t.matrixWorld),s+=`v `+d.x+` `+d.y+` `+d.z+`
`;if(_!==void 0)for(let e=0,t=_.count;e<t;e++,i++)m.fromBufferAttribute(_,e),s+=`vt `+m.x+` `+m.y+`
`;if(g!==void 0){o.getNormalMatrix(t.matrixWorld);for(let e=0,t=g.count;e<t;e++,r++)p.fromBufferAttribute(g,e),p.applyMatrix3(o).normalize(),s+=`vn `+p.x+` `+p.y+` `+p.z+`
`}if(v!==null)for(let e=0,t=v.count;e<t;e+=3){for(let t=0;t<3;t++){let n=v.getX(e+t)+1;h[t]=c+n+(g||_?`/`+(_?l+n:``)+(g?`/`+(u+n):``):``)}s+=`f `+h.join(` `)+`
`}else for(let e=0,t=f.count;e<t;e+=3){for(let t=0;t<3;t++){let n=e+t+1;h[t]=c+n+(g||_?`/`+(_?l+n:``)+(g?`/`+(u+n):``):``)}s+=`f `+h.join(` `)+`
`}c+=n,l+=i,u+=r}function _(e){let t=0,n=e.geometry,r=e.type,i=n.getAttribute(`position`);if(s+=`o `+e.name+`
`,i!==void 0)for(let n=0,r=i.count;n<r;n++,t++)d.fromBufferAttribute(i,n),d.applyMatrix4(e.matrixWorld),s+=`v `+d.x+` `+d.y+` `+d.z+`
`;if(r===`Line`){s+=`l `;for(let e=1,t=i.count;e<=t;e++)s+=c+e+` `;s+=`
`}if(r===`LineSegments`)for(let e=1,t=e+1,n=i.count;e<n;e+=2,t=e+1)s+=`l `+(c+e)+` `+(c+t)+`
`;c+=t}function v(e){let n=0,r=e.geometry,i=r.getAttribute(`position`),o=r.getAttribute(`color`);if(s+=`o `+e.name+`
`,i!==void 0){for(let r=0,c=i.count;r<c;r++,n++)d.fromBufferAttribute(i,r),d.applyMatrix4(e.matrixWorld),s+=`v `+d.x+` `+d.y+` `+d.z,o!==void 0&&(f.fromBufferAttribute(o,r),t.workingToColorSpace(f,a),s+=` `+f.r+` `+f.g+` `+f.b),s+=`
`;s+=`p `;for(let e=1,t=i.count;e<=t;e++)s+=c+e+` `;s+=`
`}c+=n}return o.traverse(function(e){e.isMesh===!0&&g(e),e.isLine===!0&&_(e),e.isPoints===!0&&v(e)}),s}};export{o as OBJExporter};