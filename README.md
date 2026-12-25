# Lua Telemetry SCRIPT - MT12

<b>  Version a jour: 23/12/2026  </b><br><br>

Main Telemetry script for the MT12 <br>
With EdgeTX 2.11 Firmware to Flash (MT12 and receiver ER6G) <br>
With ESP32 S3 firmware and GERBER files <br><br>

### ELRS settings

GENERAL<br>
- Rate: 500 Hz   (sans le F ou D)<br>
- Switch mode:  Wide<br>
- Telem ratio : 1/2<br>
- Power : dynamic avec max 250mw <br><br>

RADIOMASTER ER6G<br>
![ER6](Config-ER6.JPG) <br>

HAPPYMODEL EPW6 <br>
![ER6](52.jpg) <br><br>

### HARDWARE
- Gps for auto lap timer <br>
- Seeed XIAO ESP32 S3 <br>
- Matek Micro BEC 6-30V to 5V/9V-ADJ <br>
- 2S-3S 8A Mini Brushless ESC DC5V-16V - control: Duty cycle 0/100% (ELRS setting) - for the motor fan motor (1104 outrunner motor) <br>
- YJ-38/8 DC 12V 24V Circular Micro Holding Electric Magnet Lifting 15KG Solenoid Sucker Electromagnet <br>
- DRV8876 Single Brushed DC Motor Driver Carrier 4036 - control: Duty cycle 0/100% (ELRS setting)  - for the Rear electromagnet brake (24V directly on the 6S lipo)  <br>
- 2x FrSky Taranis X9D PLUS/X9E 6 Position Switch Pot Knob for the MT12 expansion module<br>
- Hobbywing Mini28 esc<br> 
- Hobbywing XR8 Plus G2S ESC for telemetry data<br><br> <br> 



## *MAIN*

Start screen <br>
![Main screen](10.JPG)   <br><br> 

Main view and Telemetry view <br>
![Main screen](11.JPG)   <br>
![Main screen](12.JPG)  ![Main screen](13.JPG)  ![Main screen](14.JPG) <br> <br>

Log session <br>
![Main screen](15.JPG)  ![Main screen](16.JPG)   <br> <br>

Setup memory <br>
![Main screen](17.JPG)   <br>  <br> <br>

## *CONFIG*

Auto lap timer <br>
![Main screen](20.JPG)  ![Main screen](21.JPG)  ![Main screen](22.JPG) <br> 
 ![Main screen](23.JPG) <br>  <br>

Settings <br>
![Main screen](24.JPG)  ![Main screen](25.JPG)  ![Main screen](26.JPG) <br> 
![Main screen](27.JPG)  ![Main screen](28.JPG)  ![Main screen](29.JPG) <br> 
![Main screen](30.JPG)  ![Main screen](31.JPG)   <br>  <br> 

Log viewer <br>
![Main screen](32.JPG)  ![Main screen](33.JPG)   <br>  <br> 

Auto naming - sessions <br>
 ![Main screen](34.JPG) <br>  <br>

Channels viewer <br>
  ![Main screen](35.JPG) <br>  <br><br>

## *HELP*

![Main screen](36.JPG) ... ![Main screen](37.JPG) ... ![Main screen](38.JPG) <br>  <br><br>

## *NOTE*

![Main screen](39.png) <br>  <br><br>

## *REGLAGE ESC*

![Main screen](50.png) <br>  <br><br>

## *MODEL SELECT*

![Main screen](51.png) <br>  <br><br>

# *PCB*

 PCB for Receiver EPW6 <br>
 ![Main screen](PCB.png) <br>

ESP32 S3 PCB for Receiver ER6G <br>
 ![Main screen](00.JPG) <br>
 ![Main screen](42.jpg) <br>
 ![Main screen](43.png) <br>
 ![Main screen](40.png) 
