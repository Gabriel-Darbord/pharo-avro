"
I let Zinc read an answer from a transport of HTTP2, with or without TLS. I know the messages that Zinc sends to a binary stream, and no others.

```
| transport request stream |
transport := H2SocketTransport connectTo: 'localhost' port: 8081 within: 5.
request := 'GET /subjects HTTP/1.1' , String crlf , 'Host: localhost' , String crlf , String crlf.
transport send: request asByteArray count: request size within: 5.
stream := AvroRegistryStream on: transport until: Time millisecondClockValue + 5000.
[ ZnResponse readBinaryFrom: stream ] ensure: [ transport closeSoon ]
```

I wait for bytes until the deadline, a value of the millisecond clock, and signal an H2TransportError after it.

Zinc takes an answer that is cut off for a short one. So I remember with hasEnded whether somebody wanted more than there was.
"
Class {
	#name : 'AvroRegistryStream',
	#superclass : 'Object',
	#instVars : [
		'transport',
		'deadline',
		'buffer',
		'position',
		'limit',
		'hasEnded'
	],
	#category : 'Avro-Registry-Connection',
	#package : 'Avro-Registry',
	#tag : 'Connection'
}

{ #category : 'instance creation' }
AvroRegistryStream class >> on: aTransport until: aMillisecondClockValue [

	^ self new
		  setTransport: aTransport deadline: aMillisecondClockValue;
		  yourself
]

{ #category : 'testing' }
AvroRegistryStream >> atEnd [

	position > limit ifTrue: [
			self fill.
			hasEnded := position > limit ].
	^ hasEnded
]

{ #category : 'private' }
AvroRegistryStream >> fill [
	"Wait until there are bytes in the empty buffer, or the connection has ended. Bytes can have come between the last look and the end."

	position := 1.
	[ self receive ] whileFalse: [
			transport isOpen ifFalse: [
					self receive.
					^ self ].
			self waitForInput ]
]

{ #category : 'testing' }
AvroRegistryStream >> hasEnded [
	"Whether somebody has come to the end of the connection."

	^ hasEnded
]

{ #category : 'testing' }
AvroRegistryStream >> isBinary [

	^ true
]

{ #category : 'reading' }
AvroRegistryStream >> next [

	| byte |
	self atEnd ifTrue: [ ^ nil ].
	byte := buffer at: position.
	position := position + 1.
	^ byte
]

{ #category : 'reading' }
AvroRegistryStream >> next: anInteger [

	^ self next: anInteger into: (ByteArray new: anInteger)
]

{ #category : 'reading' }
AvroRegistryStream >> next: anInteger into: aCollection [
	"Answer the collection, or a shorter copy at the end."

	| read |
	read := self readInto: aCollection startingAt: 1 count: anInteger.
	^ read = aCollection size
		  ifTrue: [ aCollection ]
		  ifFalse: [ aCollection first: read ]
]

{ #category : 'reading' }
AvroRegistryStream >> peek [

	^ self atEnd
		  ifTrue: [ nil ]
		  ifFalse: [ buffer at: position ]
]

{ #category : 'reading' }
AvroRegistryStream >> readInto: aCollection startingAt: start count: count [
	"Answer how many bytes there were: less than the count only at the end."

	| read |
	read := 0.
	[ read < count and: [ self atEnd not ] ] whileTrue: [
			| size |
			size := count - read min: limit - position + 1.
			aCollection
				replaceFrom: start + read
				to: start + read + size - 1
				with: buffer
				startingAt: position.
			position := position + size.
			read := read + size ].
	^ read
]

{ #category : 'private' }
AvroRegistryStream >> receive [
	"Answer whether there was something to take."

	limit := transport receiveInto: buffer startingAt: 1.
	^ limit > 0
]

{ #category : 'initialization' }
AvroRegistryStream >> setTransport: aTransport deadline: anInteger [

	transport := aTransport.
	deadline := anInteger.
	buffer := ByteArray new: 16384.
	position := 1.
	limit := 0.
	hasEnded := false
]

{ #category : 'private' }
AvroRegistryStream >> waitForInput [

	| rest |
	rest := deadline - Time millisecondClockValue.
	rest > 0 ifFalse: [ H2TransportError signal: 'The answer did not come in time' ].
	transport waitForInput: (rest min: 1000)
]
