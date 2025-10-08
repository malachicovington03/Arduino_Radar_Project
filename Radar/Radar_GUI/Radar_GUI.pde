/*******************************************************
 *  Reel-Style Radar GUI  (Processing 4.x)
 *  – Broad green sweep with tail
 *  – Red hit bar if dist < ALARM_CM
 *  – 30° spokes, 20 cm rings
 *  – Press  D  to toggle demo mode
 *******************************************************/

import processing.serial.*;

Serial   myPort;
boolean  demoMode = false;                       // toggle with D
int      lastSerial = 0;                        // ms stamp

/* sweep + range data */
float angle = 0, dist = 0;
final int MAX_CM    = 120;                      // edge of screen
final int RING_STEP = 20;                       // cm per ring
final int SPOKE_STEP= 30;                       // deg
final float FAN_W   = 7;                        // deg half-width
final int  ALARM_CM = 35;                       // red nearer than this
float pxPerCm;

/* tail buffer */
PGraphics tail;

/* ── smoother demo-object drift vars ── */
float virtDist  = 20;                           // starting demo distance (cm)
int   driftTimer = 0;                           // timestamp for next drift

void setup() {
  size(750, 500);                               // good for 13-inch screen
  tail = createGraphics(width, height);
  tail.beginDraw(); tail.background(0); tail.endDraw();
  textFont(createFont("Courier", 15));

  /* open first non-Bluetooth port if possible */
  for (String p : Serial.list())
    if (!p.toLowerCase().contains("bluetooth")) {
      try { myPort = new Serial(this, p, 9600); myPort.bufferUntil('\n');
            demoMode = false; println("Live on " + p); }
      catch(Exception e){ println("busy → demo mode"); }
      break;
    }
}

void draw() {

  /* ───── realistic demo generator ───── */
  if (demoMode || millis() - lastSerial > 3000) {

    /* 0→180→0 triangular sweep like servo */
    angle = (frameCount * 0.8f) % 360;
    if (angle > 180) angle = 360 - angle;

    /* every 250 ms, drift virtual object ±2 cm */
    if (millis() - driftTimer > 250) {
      virtDist += random(-5, 5);               // slow wander
      virtDist  = constrain(virtDist, 25, 90); // keep on screen
      driftTimer = millis();
    }

    /* tiny ±1 cm measurement noise */
    dist = virtDist + random(-1, 1);
  }

  background(0);
  pxPerCm = (width/2f)/MAX_CM;
  translate(width/2f, height-35);              // origin just above status bar

  /* fade previous tail */
  tail.beginDraw();
  tail.noStroke(); tail.fill(0,30);            // trail fade speed
  tail.rect(0,0,width,height);
  tail.endDraw();
  image(tail, -width/2f, -height+35);

  /* ::::: GRID ::::: */
  stroke(0,200,0,150); strokeWeight(1); noFill();
  for (int r = RING_STEP; r<=MAX_CM; r+=RING_STEP)
    arc(0,0,r*pxPerCm*2,r*pxPerCm*2, PI, TWO_PI);

  for (int a = 0; a<=180; a+=SPOKE_STEP) {
    float x =  cos(radians(a))*MAX_CM*pxPerCm;
    float y = -sin(radians(a))*MAX_CM*pxPerCm;
    line(0,0,x,y);
  }

  /* ::::: LIVE FAN ::::: */
  float ax1 = radians(angle - FAN_W);
  float ax2 = radians(angle + FAN_W);
  int fanSegments = 25;
  noStroke();
  for (int i=0;i<fanSegments;i++) {
    float t = map(i,0,fanSegments-1,ax1,ax2);
    float x = cos(t)*MAX_CM*pxPerCm;
    float y = -sin(t)*MAX_CM*pxPerCm;
    int alpha = int(map(i,0,fanSegments-1,255,80)); // bright → faint
    fill(0,255,0,alpha);
    triangle(0,0,x,y,
             cos(t+0.002)*MAX_CM*pxPerCm,
             -sin(t+0.002)*MAX_CM*pxPerCm);
  }

  /* red/green bar to object */
  float ox = cos(radians(angle))*dist*pxPerCm;
  float oy = -sin(radians(angle))*dist*pxPerCm;
  stroke(dist<ALARM_CM?color(255,0,0):color(0,255,0));
  strokeWeight(4);
  line(0,0,ox,oy);

  /* stamp bar on tail */
  tail.beginDraw();
  tail.pushMatrix();
  tail.translate(width/2f, height-35);
  tail.stroke(dist<ALARM_CM?color(255,0,0,180):color(0,255,0,180));
  tail.strokeWeight(4);
  tail.line(0,0,ox,oy);
  tail.popMatrix();
  tail.endDraw();

  /* ::::: STATUS BAR ::::: */
  resetMatrix(); fill(0,255,0);
  textAlign(CENTER);
  text("Malachi's Radar", width*0.15f, height-12);
  text("Angle: "+nf(angle,0,1)+"°", width*0.50f, height-12);
  text("Distance: "+nf(dist,0,1)+" cm", width*0.82f, height-12);
}

/* receive real data */
void serialEvent(Serial s){
  String ln = trim(s.readStringUntil('\n'));
  if (ln!=null && ln.contains(",")) {
    String[] v = split(ln,',');
    if (v.length==2) {
      angle = constrain(float(v[0]),0,180);
      dist  = constrain(float(v[1]),0,MAX_CM);
      lastSerial = millis();
    }
  }
}

/* toggle demo */
void keyPressed(){ if (key=='d'||key=='D') demoMode=!demoMode; }
