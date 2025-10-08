#include <Servo.h>

/* pin assignments */
const byte trigPin  = 9;
const byte echoPin  = 10;
const byte servoPin = 11;

Servo radar;

/* sweep parameters */
const byte  STEP  = 2;     // degrees per move
const unsigned int DWELL = 30;   // ms between moves

int  currentAngle = 0;
int  direction    = STEP;  // +2 up, -2 down
unsigned long lastMove = 0;

void setup() {
  Serial.begin(9600);
  radar.attach(servoPin);
  pinMode(trigPin, OUTPUT);
  pinMode(echoPin, INPUT);
}

unsigned int readDistance() {
  unsigned int samples[3];
  for (byte i = 0; i < 3; i++) {
    digitalWrite(trigPin, LOW);  delayMicroseconds(2);
    digitalWrite(trigPin, HIGH); delayMicroseconds(10);
    digitalWrite(trigPin, LOW);
    unsigned long t = pulseIn(echoPin, HIGH, 25000); // 25 ms timeout
    samples[i] = t ? t * 0.034 / 2 : 400;            // 400 cm = “no echo”
  }
  // median of 3 samples
  if (samples[0] > samples[1]) swap(samples[0], samples[1]);
  if (samples[1] > samples[2]) swap(samples[1], samples[2]);
  if (samples[0] > samples[1]) swap(samples[0], samples[1]);
  return samples[1];
}

void loop() {
  unsigned long now = millis();
  if (now - lastMove >= DWELL) {
    lastMove = now;

    radar.write(currentAngle);
    unsigned int dist = readDistance();

    // plain CSV for Processing:  angle,distance\n
    Serial.print(currentAngle);
    Serial.print(',');
    Serial.println(dist);

    currentAngle += direction;
    if (currentAngle >= 180 || currentAngle <= 0) direction = -direction;
  }
}

void swap(unsigned int &a, unsigned int &b) { unsigned int t = a; a = b; b = t; }
