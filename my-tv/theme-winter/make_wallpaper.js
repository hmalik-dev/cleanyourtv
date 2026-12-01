ObjC.import('AppKit');
var W=1920,H=1080, out=$.NSProcessInfo.processInfo.arguments.objectAtIndex(4).js;
var rep=$.NSBitmapImageRep.alloc.initWithBitmapDataPlanesPixelsWidePixelsHighBitsPerSampleSamplesPerPixelHasAlphaIsPlanarColorSpaceNameBytesPerRowBitsPerPixel(null,W,H,8,4,true,false,$.NSCalibratedRGBColorSpace,0,0);
$.NSGraphicsContext.saveGraphicsState;
$.NSGraphicsContext.setCurrentContext($.NSGraphicsContext.graphicsContextWithBitmapImageRep(rep));
function C(r,g,b,a){return $.NSColor.colorWithCalibratedRedGreenBlueAlpha(r/255,g/255,b/255,a);}
// night sky: deep navy at top -> near-black at bottom
var g=$.NSGradient.alloc.initWithColorsAndLocationsColorSpace ? null : null;
g=$.NSGradient.alloc.initWithStartingColorEndingColor(C(7,9,16,1),C(16,26,46,1));
g.drawInRectAngle($.NSMakeRect(0,0,W,H),90);
// faint cool glow top-right
var rg=$.NSGradient.alloc.initWithStartingColorEndingColor(C(70,100,150,0.16),C(70,100,150,0));
rg.drawFromCenterRadiusToCenterRadiusOptions($.NSMakePoint(1550,1000),0,$.NSMakePoint(1550,1000),700,0);
// deterministic random
var s=20261130; function R(){s=(s*1103515245+12345)%2147483648; return s/2147483648;}
function dot(x,y,r,a){ // soft flake: halo + core
  C(235,242,255,a*0.25).setFill; $.NSBezierPath.bezierPathWithOvalInRect($.NSMakeRect(x-r*2.2,y-r*2.2,r*4.4,r*4.4)).fill;
  C(240,246,255,a).setFill; $.NSBezierPath.bezierPathWithOvalInRect($.NSMakeRect(x-r,y-r,r*2,r*2)).fill;}
function crystal(x,y,len,a,rot){ // thin six-armed snowflake
  var p=$.NSBezierPath.bezierPath; p.setLineWidth(Math.max(1.2,len/9)); p.setLineCapStyle(1);
  for(var k=0;k<6;k++){var t=rot+k*Math.PI/3, cx=Math.cos(t), sy=Math.sin(t);
    p.moveToPoint($.NSMakePoint(x,y)); p.lineToPoint($.NSMakePoint(x+cx*len,y+sy*len));
    var bx=x+cx*len*0.55, by=y+sy*len*0.55, b=len*0.28;
    [t+0.6,t-0.6].forEach(function(u){p.moveToPoint($.NSMakePoint(bx,by)); p.lineToPoint($.NSMakePoint(bx+Math.cos(u)*b,by+Math.sin(u)*b));});}
  C(235,243,255,a).setStroke; p.stroke;}
// weight: denser near top and sides, sparse behind the dock (center band)
function keep(x,y){var top=y/H, side=Math.abs(x-W/2)/(W/2); var p=0.15+0.85*Math.pow(top,1.6)+0.35*side*side; return R()<p;}
var n=0; while(n<150){var x=R()*W,y=R()*H; if(!keep(x,y)) continue; n++;
  var d=R(); dot(x,y,0.8+d*d*2.6,0.18+d*0.5);}
// a few crystals, top area only
[[180,930,22],[640,1010,14],[1270,960,18],[1760,820,26],[1010,880,10],[80,640,12],[1850,520,13],[420,760,9]].forEach(function(c){crystal(c[0],c[1],c[2],0.32,R()*Math.PI);});
$.NSGraphicsContext.restoreGraphicsState;
var props=$.NSDictionary.dictionaryWithObjectForKey($.NSNumber.numberWithFloat(0.86),$.NSImageCompressionFactor);
rep.representationUsingTypeProperties($.NSBitmapImageFileTypeJPEG,props).writeToFileAtomically(out,true);
