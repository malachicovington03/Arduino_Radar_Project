/*******************************************************
 *  Reel-Style Radar GUI  (Processing 4.x) — live only
 *******************************************************/

import processing.serial.*;

Serial myPort;                     // serial connection
int    lastSerial = 0;             // ms of last data packet

/* incoming data */
float angle = 0, dist = 0;
final int  MAX_CM     = 120;
final int  RING_STEP  = 20;
final int  SPOKE_STEP = 30;
final float FAN_W     = 7;
final int  ALARM_CM   = 35;
float pxPerCm;

/* fading tail buffer */
PGraphics tail;

void setup() {
  size(750, 500);
  textFont(createFont("Courier", 15));

  tail = createGraphics(width, height);
  tail.beginDraw(); tail.background(0); tail.endDraw();

  /* ------------- open your Uno’s port ---------------- */
  String portName = "/dev/cu.usbmodem101";   // ← adjust if needed
  try {
    myPort = new Serial(this, portName, 9600);
    myPort.bufferUntil('\n');
    println("✅ Connected to " + portName);
  } catch (Exception e) {
    println("❌  Could not open " + portName + " — " + e.getMessage());
  }
}

void draw() {

  /* no packets for 3 s → waiting screen */
  if (millis() - lastSerial > 3000) {
    background(0);
    fill(0, 255, 0);
    textAlign(CENTER);
    text("Waiting for serial data…", width/2f, height/2f);
    return;
  }

  background(0);
  pxPerCm = (width/2f) / MAX_CM;
  translate(width/2f, height-35);         // origin just above status bar

  /* fade previous trails */
  tail.beginDraw();
  tail.noStroke();
  tail.fill(0, 30);                       // lower = longer trail
  tail.rect(0,0,width,height);
  tail.endDraw();
  image(tail, -width/2f, -height+35);

  /* ===== GRID ===== */
  stroke(0, 200, 0, 150); strokeWeight(1); noFill();
  for (int r=RING_STEP; r<=MAX_CM; r+=RING_STEP)
    arc(0,0,r*pxPerCm*2,r*pxPerCm*2, PI, TWO_PI);

  for (int a=0; a<=180; a+=SPOKE_STEP) {
    float gx = cos(radians(a))*MAX_CM*pxPerCm;
    float gy = -sin(radians(a))*MAX_CM*pxPerCm;
    line(0,0,gx,gy);
  }

  /* ===== SWEEP FAN ===== */
  float ax1 = radians(angle - FAN_W);
  float ax2 = radians(angle + FAN_W);
  int fanSeg = 25;
  noStroke();
  for (int i=0; i<fanSeg; i++) {
    float t = map(i,0,fanSeg-1,ax1,ax2);
    float fx = cos(t)*MAX_CM*pxPerCm;
    float fy = -sin(t)*MAX_CM*pxPerCm;
    int al  = int(map(i,0,fanSeg-1,255,80));
    fill(0,255,0,al);
    triangle(0,0,fx,fy,
             cos(t+0.002)*MAX_CM*pxPerCm,
             -sin(t+0.002)*MAX_CM*pxPerCm);
  }

  /* beam to detected object */
  float ox = cos(radians(angle))*dist*pxPerCm;
  float oy = -sin(radians(angle))*dist*pxPerCm;
  int beamCol = (dist < ALARM_CM) ? color(255,0,0) : color(0,255,0);
  stroke(beamCol); strokeWeight(4);
  line(0,0,ox,oy);

  /* stamp beam on tail */
  tail.beginDraw();
  tail.pushMatrix();
  tail.translate(width/2f, height-35);
  tail.stroke(beamCol, 180);
  tail.strokeWeight(4);
  tail.line(0,0,ox,oy);
  tail.popMatrix();
  tail.endDraw();

  /* ===== STATUS BAR ===== */
  resetMatrix(); fill(0,255,0); textAlign(CENTER);
  text("Malachi's Radar",  width*0.15f, height-12);
  text("Angle: " + nf(angle,0,1) + "°", width*0.50f, height-12);
  text("Distance: " + nf(dist ,0,1) + " cm", width*0.82f, height-12);
}

void serialEvent(Serial s) {
  String ln = trim(s.readStringUntil('\n'));
  if (ln != null && ln.indexOf(',') > 0) {
    String[] v = split(ln, ',');
    if (v.length == 2) {
      angle = constrain(float(v[0]), 0, 180);
      dist  = constrain(float(v[1]), 0, MAX_CM);
      lastSerial = millis();
    }
  }
}
