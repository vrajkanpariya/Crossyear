const cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x));
const eio=p=>p<.5?4*p*p*p:1-Math.pow(-2*p+2,3)/2;
function hash(a,b){let h=(a*374761393+b*668265263)^0x5bd1e995;h=(h^(h>>>13))*1274126177;return ((h^(h>>>16))>>>0)/4294967295}
const ROWS=14,out={intro:[],fill:[]};
for(let i=0;i<60;i++){const col=i%12,row=Math.floor(i/12);const st=.1+(col+row)*.07;const ot=st+.5+hash(row,col)*.6;if(hash(col,row)<.58)out.intro.push(+ot.toFixed(3))}
const a=14.5,N=12*ROWS;
for(let m=0;m<12;m++)for(let d=0;d<ROWS;d++){if(m===0&&d===0)continue;if(hash(m,d+7)>=.72)continue;const i=m*ROWS+d;out.fill.push(+(a+.6+eio(i/N)*3.4+.12).toFixed(3))}
console.log(JSON.stringify(out));
