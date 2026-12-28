"
I send requests to a schema registry over HTTP/1.1 and answer the JSON values that come back. A path is given as its parts, which I encode.

```
(AvroRegistryConnection on: 'http://localhost:8081') get: #( 'subjects' )
```

Each request has a connection of its own: a program asks for a schema once, so there is little to win by keeping one open. I do not follow a redirection, because the password would go to another server.

I use the transports of HTTP2, because Zinc accepts any certificate and cannot be told which authorities to trust.
"
Class {
	#name : 'AvroRegistryConnection',
	#superclass : 'Object',
	#instVars : [
		'url',
		'authorization',
		'headers',
		'tlsSettings',
		'timeout'
	],
	#category : 'Avro-Registry-Connection',
	#package : 'Avro-Registry',
	#tag : 'Connection'
}

{ #category : 'instance creation' }
AvroRegistryConnection class >> on: aStringOrUrl [
	"The address can have a path, and a user with a password."

	^ self new
		  setUrl: aStringOrUrl asZnUrl;
		  yourself
]

{ #category : 'accessing' }
AvroRegistryConnection >> booleanAt: aKey in: aJsonValue [

	^ self valueAt: aKey in: aJsonValue if: [ :value | #( true false ) includes: value ]
]

{ #category : 'private - answers' }
AvroRegistryConnection >> bytesOf: aResponse [

	^ aResponse entity ifNil: [ #[  ] ] ifNotNil: [ :entity | entity bytes ]
]

{ #category : 'private - requests' }
AvroRegistryConnection >> checkHeader: aString [
	"The end of a line would begin a header that nobody wanted. The value can be a secret, so the error does not show it."

	(aString anySatisfy: [ :each | each asInteger < 32 ]) ifTrue: [
		AvroRegistryError signal: 'a header of a request cannot contain a control character' ]
]

{ #category : 'private - connection' }
AvroRegistryConnection >> connectWithin: seconds [

	^ url scheme = #https
		  ifTrue: [
				  H2TLSTransport
					  connectTo: url host
					  port: url portOrDefault
					  settings: tlsSettings
					  speaking: 'http/1.1'
					  within: seconds ]
		  ifFalse: [ H2SocketTransport connectTo: url host port: url portOrDefault within: seconds ]
]

{ #category : 'private - requests' }
AvroRegistryConnection >> contentType [

	^ 'application/vnd.schemaregistry.v1+json'
]

{ #category : 'private - connection' }
AvroRegistryConnection >> exchange: aByteArray [
	"Answer the response of the registry. The time counts for all of it."

	| deadline |
	deadline := Time millisecondClockValue + timeout asMilliSeconds.
	^ [
		  | transport |
		  transport := self connectWithin: timeout asMilliSeconds / 1000.
		  [
			  transport send: aByteArray count: aByteArray size within: (deadline - Time millisecondClockValue max: 1) / 1000.
			  self readResponseFrom: (AvroRegistryStream on: transport until: deadline) ] ensure: [ transport closeSoon ] ]
		  on: H2TransportError
		  do: [ :error | self failUnavailable: error messageText ]
]

{ #category : 'private - errors' }
AvroRegistryConnection >> failCutOff [

	^ self failUnavailable: 'The connection ended before the answer'
]

{ #category : 'private - answers' }
AvroRegistryConnection >> failFor: aResponse request: aString [
	"A registry says why in JSON. What stands before it, such as a proxy, may not."

	| json |
	json := self jsonOf: aResponse ifNone: [ nil ].
	json isDictionary ifFalse: [ json := Dictionary new ].
	^ ((self isUnavailable: aResponse code)
		   ifTrue: [ AvroRegistryUnavailableError ]
		   ifFalse: [ AvroRegistryError ]) new
		  statusCode: aResponse code;
		  errorCode: (json at: 'error_code' ifAbsent: [ nil ]);
		  signal: (self textWith: ('answers {1} to {2}: {3}' format: {
								    aResponse code.
								    aString.
								    (json at: 'message' ifAbsent: [ aResponse statusLine reason ]) }))
]

{ #category : 'private - errors' }
AvroRegistryConnection >> failUnavailable: aString [

	^ AvroRegistryUnavailableError signal: (self textWith: 'does not answer: ' , aString)
]

{ #category : 'private - errors' }
AvroRegistryConnection >> failWith: aString [

	^ AvroRegistryError signal: (self textWith: aString)
]

{ #category : 'requests' }
AvroRegistryConnection >> get: path [

	^ self get: path query: ''
]

{ #category : 'requests' }
AvroRegistryConnection >> get: path query: aString [

	^ self
		  send: 'GET'
		  path: path
		  query: aString
		  body: nil
]

{ #category : 'accessing - options' }
AvroRegistryConnection >> headerAt: aString put: aValue [

	headers at: aString put: aValue
]

{ #category : 'private - requests' }
AvroRegistryConnection >> headersFor: aJsonValueOrNil size: anInteger [

	| all |
	all := OrderedDictionary new.
	all
		at: 'Host' put: url authority;
		at: 'User-Agent' put: 'pharo-avro';
		at: 'Accept' put: self contentType;
		at: 'Connection' put: 'close'.
	aJsonValueOrNil ifNotNil: [
			all
				at: 'Content-Type' put: self contentType;
				at: 'Content-Length' put: anInteger asString ].
	authorization ifNotNil: [ all at: 'Authorization' put: authorization value ].
	^ all
		  addAll: headers;
		  yourself
]

{ #category : 'initialization' }
AvroRegistryConnection >> initialize [

	super initialize.
	headers := OrderedDictionary new.
	timeout := 30 seconds.
	tlsSettings := H2ClientTLSSettings new
]

{ #category : 'private - errors' }
AvroRegistryConnection >> isUnavailable: aStatusCode [
	"408 and 429 say to come again, and from 500 on the fault is on the side of the registry."

	^ aStatusCode >= 500 or: [ #( 408 429 ) includes: aStatusCode ]
]

{ #category : 'private - answers' }
AvroRegistryConnection >> jsonOf: aResponse ifNone: aBlock [

	^ [ AvroJsonReader parse: (self bytesOf: aResponse) utf8Decoded ]
		  on: AvroJsonError , ZnCharacterEncodingError
		  do: aBlock
]

{ #category : 'accessing' }
AvroRegistryConnection >> listFrom: aJsonValue [
	"Answer a whole answer that has to be a list."

	^ aJsonValue isArray
		  ifTrue: [ aJsonValue ]
		  ifFalse: [ self failWith: 'gave an answer that is not a list' ]
]

{ #category : 'accessing' }
AvroRegistryConnection >> numberAt: aKey in: aJsonValue [
	"Answer the number of a schema or of a version. The one of a schema has 32 bits in a message."

	^ self valueAt: aKey in: aJsonValue if: [ :value | value isInteger and: [ value between: 0 and: 16rFFFFFFFF ] ]
]

{ #category : 'private - requests' }
AvroRegistryConnection >> pathOf: aZnUrl [
	"The parts of the path. Zinc keeps a slash at the end as a character."

	^ aZnUrl hasPath
		  ifTrue: [ aZnUrl segments reject: [ :each | each isCharacter or: [ each isEmpty ] ] ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'requests' }
AvroRegistryConnection >> post: aJsonValue to: path [

	^ self post: aJsonValue to: path query: ''
]

{ #category : 'requests' }
AvroRegistryConnection >> post: aJsonValue to: path query: aString [

	^ self
		  send: 'POST'
		  path: path
		  query: aString
		  body: aJsonValue
]

{ #category : 'printing' }
AvroRegistryConnection >> printOn: aStream [

	super printOn: aStream.
	url ifNotNil: [
			aStream
				<< ' on ';
				print: url ]
]

{ #category : 'requests' }
AvroRegistryConnection >> put: aJsonValue to: path [

	^ self
		  send: 'PUT'
		  path: path
		  query: ''
		  body: aJsonValue
]

{ #category : 'private - connection' }
AvroRegistryConnection >> readResponseFrom: aStream [
	"Zinc signals errors of many classes when the bytes are not HTTP. An answer that does not say how long it is ends with the connection. Then nobody can see whether it is whole, but there has to be something."

	| response mayEnd |
	response := ZnResponse new.
	mayEnd := false.
	[
		response readHeaderFrom: aStream.
		mayEnd := (response headers hasContentLength or: [ response hasTransferEncoding ]) not.
		response entity: ((response entityReaderOn: aStream)
				 binary;
				 readEntity) ]
		on: Error - H2TransportError
		do: [ :error |
				aStream hasEnded ifTrue: [ ^ self failCutOff ].
				^ self failWith: 'does not answer as HTTP does: ' , error messageText ].
	(aStream hasEnded and: [ (mayEnd and: [ (self bytesOf: response) isNotEmpty ]) not ]) ifTrue: [ ^ self failCutOff ].
	^ response
]

{ #category : 'private - requests' }
AvroRegistryConnection >> requestFor: aMethodName target: aString body: aJsonValueOrNil [

	| body |
	body := aJsonValueOrNil ifNil: [ #[  ] ] ifNotNil: [ (AvroJsonWriter print: aJsonValueOrNil) utf8Encoded ].
	^ (String streamContents: [ :stream |
			   stream << aMethodName << ' ' << aString << ' HTTP/1.1' << String crlf.
			   (self headersFor: aJsonValueOrNil size: body size) keysAndValuesDo: [ :key :value |
					   self checkHeader: key.
					   self checkHeader: value.
					   stream << key << ': ' << value << String crlf ].
			   stream << String crlf ]) utf8Encoded , body
]

{ #category : 'private - requests' }
AvroRegistryConnection >> send: aMethodName path: path query: aQuery body: aJsonValueOrNil [

	| target response |
	target := String streamContents: [ :stream |
			          (self pathOf: url) , path do: [ :each | self write: each asString on: stream ].
			          stream nextPutAll: aQuery ].
	response := self exchange: (self requestFor: aMethodName target: target body: aJsonValueOrNil).
	^ self valueOf: response request: ('{1} {2}' format: {
				   aMethodName.
				   target })
]

{ #category : 'initialization' }
AvroRegistryConnection >> setUrl: aZnUrl [
	"The password leaves the address, so that no error shows it."

	((#( #http #https ) includes: aZnUrl scheme) and: [ aZnUrl hasHost ]) ifFalse: [
		^ AvroRegistryError signal: 'the address of a registry begins with http:// or https:// and has a host' ].
	url := ZnUrl new
		       scheme: aZnUrl scheme;
		       host: aZnUrl host;
		       yourself.
	aZnUrl hasPort ifTrue: [ url port: aZnUrl port ].
	(self pathOf: aZnUrl) do: [ :each | url addPathSegment: each ].
	aZnUrl username ifNotNil: [ :user | self user: user password: (aZnUrl password ifNil: [ '' ]) ]
]

{ #category : 'accessing' }
AvroRegistryConnection >> stringAt: aKey in: aJsonValue [

	^ self valueAt: aKey in: aJsonValue if: [ :value | value isString ]
]

{ #category : 'private - errors' }
AvroRegistryConnection >> textWith: aString [

	^ 'the schema registry {1} {2}' format: {
			  url printString.
			  aString }
]

{ #category : 'accessing - options' }
AvroRegistryConnection >> timeout [

	^ timeout
]

{ #category : 'accessing - options' }
AvroRegistryConnection >> timeout: aDuration [

	timeout := aDuration
]

{ #category : 'accessing - options' }
AvroRegistryConnection >> tlsSettings [

	^ tlsSettings
]

{ #category : 'accessing - options' }
AvroRegistryConnection >> token: aStringOrBlock [
	"The block is evaluated for each request, so it can answer a new token when the old one ends."

	authorization := [ 'Bearer ' , aStringOrBlock value ]
]

{ #category : 'accessing' }
AvroRegistryConnection >> url [

	^ url
]

{ #category : 'accessing - options' }
AvroRegistryConnection >> user: aString password: aPassword [

	authorization := [
		                 'Basic ' , ('{1}:{2}' format: {
				                  aString.
				                  aPassword }) utf8Encoded base64Encoded ]
]

{ #category : 'accessing' }
AvroRegistryConnection >> valueAt: aKey in: aJsonValue [
	"Answer a part of an answer that has to be there."

	aJsonValue isDictionary ifTrue: [ aJsonValue at: aKey ifPresent: [ :value | ^ value ] ].
	^ self failWith: ('gave an answer without {1}' format: { aKey printString })
]

{ #category : 'accessing' }
AvroRegistryConnection >> valueAt: aKey in: aJsonValue if: aBlock [
	"The same, for a value that has to be of a kind. A wrong one must not get into a message or a cache."

	| value |
	value := self valueAt: aKey in: aJsonValue.
	(aBlock value: value) ifTrue: [ ^ value ].
	^ self failWith: ('gave {1} as {2}' format: {
				   value printString.
				   aKey printString })
]

{ #category : 'private - answers' }
AvroRegistryConnection >> valueOf: aResponse request: aString [

	aResponse isSuccess ifFalse: [ ^ self failFor: aResponse request: aString ].
	^ self jsonOf: aResponse ifNone: [ self failWith: ('does not answer {1} with JSON' format: { aString }) ]
]

{ #category : 'private - requests' }
AvroRegistryConnection >> write: aPathPart on: aStream [
	"A subject can contain a slash."

	aStream
		nextPut: $/;
		nextPutAll: (ZnPercentEncoder new encode: aPathPart)
]
