#include <Servo.h>

const byte trigPin = 9, echoPin = 10, servoPin = 11;
Servo radar;

const byte STEP = 2;           // degrees per update
const unsigned int DWELL = 30; // ms between moves

int currentAngle = 0;
int direction    = STEP;       // +2 going up, -2 coming down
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
  // sort-of median (small array)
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

    
    Serial.print('<');                 // start marker
    Serial.print(currentAngle);
    Serial.print(',');
    Serial.print(dist);
    Serial.println('>');               // end marker

    currentAngle += direction;
    if (currentAngle >= 180 || currentAngle <= 0) direction = -direction;
  }
}

void swap(unsigned int &a, unsigned int &b) { unsigned int t=a; a=b; b=t; }
