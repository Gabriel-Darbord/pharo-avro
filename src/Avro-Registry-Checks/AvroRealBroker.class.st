"
I am a broker of Apache Kafka in a container, for all the checks of a run. The script registry/broker.sh starts it.

The registries and the client for Python share my network: they reach me at localhost:9092, and I expose the ports of the registries.

```
broker := AvroRealBroker current.
KafkaAdministration on: broker address
```
"
Class {
	#name : 'AvroRealBroker',
	#superclass : 'TCContainerResource',
	#category : 'Avro-Registry-Checks-Containers',
	#package : 'Avro-Registry-Checks',
	#tag : 'Containers'
}

{ #category : 'testing' }
AvroRealBroker class >> lastsWholeRun [

	^ true
]

{ #category : 'accessing' }
AvroRealBroker >> address [
	"For the clients of this image."

	^ self container addressFor: 19092
]

{ #category : 'instance creation' }
AvroRealBroker >> containerBeside: anImage [
	"A container that shares my network and has the files of the directory registry. It is not started yet."

	^ (TCContainer image: anImage)
		  copyFile: AvroRepository directory / 'registry' to: '/registry';
		  command: #(  );
		  customize: [ :request | (request at: 'HostConfig') at: 'NetworkMode' put: 'container:' , self container id ];
		  yourself
]

{ #category : 'instance creation' }
AvroRealBroker >> newContainer [
	"8081 and 8082 are the ports of the registries."

	^ (TCContainer image: 'apache/kafka:4.4.0@sha256:833b867a9585a141da455dc2b57431c65cbccb27f11c91f694444cca9f777e0f')
		  copyFile: AvroRepository directory / 'registry' / 'broker.sh' to: '/tmp/broker.sh';
		  entrypoint: #( 'bash' '/tmp/broker.sh' );
		  command: #(  );
		  exposePort: 19092;
		  exposePort: 8081;
		  exposePort: 8082;
		  waitForLog: 'Waiting for the port';
		  yourself
]

{ #category : 'running' }
AvroRealBroker >> prepareContainer: aContainer [
	"The broker says this address to its clients, so it has to know it before it starts."

	aContainer run: ('echo {1} > /tmp/port.new && mv /tmp/port.new /tmp/port' format: { (aContainer addressFor: 19092) }).
	self waitUntil: [ aContainer log output includesSubstring: 'Kafka Server started' ]
]

{ #category : 'private' }
AvroRealBroker >> waitUntil: aBlock [

	| end |
	end := DateAndTime now + 2 minutes.
	[ aBlock value ] whileFalse: [
			DateAndTime now > end ifTrue: [ ^ self error: 'the broker does not start' ].
			200 milliSeconds wait ]
]
