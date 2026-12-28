"
I am a schema registry inside the image, for tests that need no network. I listen on a free port of this machine, and know the requests that AvroSchemaRegistry sends.

I remember the requests, so a test can count them. With handler: a test says itself what I answer: a ZnResponse, or an Array with the bytes to send, which need not be HTTP. A nil gives the request to me.

```
| fake |
fake := AvroFakeRegistry new.
[ fake start.
(AvroSchemaRegistry on: fake url) subjects.
fake requestLines ] ensure: [ fake stop ]
```
"
Class {
	#name : 'AvroFakeRegistry',
	#superclass : 'Object',
	#instVars : [
		'listener',
		'process',
		'requests',
		'schemas',
		'subjects',
		'levels',
		'tellsVersion',
		'handler',
		'mutex'
	],
	#category : 'Avro-Registry-Tests-Resources',
	#package : 'Avro-Registry-Tests',
	#tag : 'Resources'
}

{ #category : 'serving' }
AvroFakeRegistry >> acceptOne [

	(listener waitForAcceptFor: 1) ifNotNil: [ :socket |
		[ self serve: socket ] forkAt: Processor userSchedulingPriority + 1 named: 'Fake schema registry, one request' ]
]

{ #category : 'accessing' }
AvroFakeRegistry >> add: aDictionary under: aSubjectName [
	"Add a schema as the JSON values of a request, without a look at it. Answer its number."

	| id |
	id := schemas indexOf: aDictionary.
	id = 0 ifTrue: [
			schemas add: aDictionary.
			id := schemas size ].
	(subjects at: aSubjectName ifAbsentPut: [ OrderedCollection new ]) add: id.
	^ id
]

{ #category : 'serving' }
AvroFakeRegistry >> answerFor: aRequest [
	"The handler of a test comes first."

	| answer |
	answer := handler ifNotNil: [ :block | block value: aRequest ].
	^ answer ifNil: [ mutex critical: [ self answerTo: aRequest ] ]
]

{ #category : 'answering' }
AvroFakeRegistry >> answerTo: aRequest [

	| path |
	path := aRequest uri segments collect: [ :each | each asString ] as: Array.
	path first = 'subjects' ifTrue: [ ^ self answerToSubjects: aRequest path: path allButFirst ].
	path first = 'compatibility' ifTrue: [ ^ self answerToCompatibility: aRequest path: path allButFirst ].
	path first = 'schemas' ifTrue: [ ^ self answerToSchema: path third asInteger ].
	path first = 'config' ifTrue: [ ^ self answerToConfig: aRequest path: path allButFirst ].
	^ ZnResponse notFound: aRequest uri
]

{ #category : 'answering' }
AvroFakeRegistry >> answerToCompatibility: aRequest path: path [
	"As Confluent's registry: the request that names a version looks only at that one, and the other one at those that the level names. I only know the latest version."

	| name level ids new reasons |
	name := path second.
	ids := subjects at: name ifAbsent: [ ^ self missingSubject: name ].
	level := self levelOf: name.
	(path size = 3 and: [ level endsWith: '_TRANSITIVE' ]) ifFalse: [ ids := ids last: 1 ].
	new := AvroSchema fromString: ((self jsonOf: aRequest) at: 'schema').
	reasons := ids
		           flatCollect: [ :each |
			           (new incompatibilitiesWith: (AvroSchema fromString: ((schemas at: each) at: 'schema'))) collect: [ :reason |
				           reason printString ] ]
		           as: Array.
	^ self json: {
			  ('is_compatible' -> reasons isEmpty).
			  ('messages' -> reasons) } asDictionary
]

{ #category : 'answering' }
AvroFakeRegistry >> answerToConfig: aRequest path: path [

	| name |
	name := path ifEmpty: [ '' ] ifNotEmpty: [ path first ].
	aRequest method = #PUT ifTrue: [
			levels at: name put: ((self jsonOf: aRequest) at: 'compatibility').
			^ self json: (self jsonOf: aRequest) ].
	(name isEmpty or: [ subjects includesKey: name ]) ifFalse: [ ^ self missingSubject: name ].
	^ self json: { ('compatibilityLevel' -> (self levelOf: name)) } asDictionary
]

{ #category : 'answering' }
AvroFakeRegistry >> answerToSchema: anId [

	^ (anId between: 1 and: schemas size)
		  ifTrue: [ self json: (schemas at: anId) ]
		  ifFalse: [ self error: 40403 status: 404 text: 'Schema not found' ]
]

{ #category : 'answering' }
AvroFakeRegistry >> answerToSubjects: aRequest path: path [

	| name ids |
	path ifEmpty: [ ^ self json: subjects keys asArray ].
	name := path first.
	(aRequest method = #POST and: [ path size = 2 ]) ifTrue: [ ^ self register: (self jsonOf: aRequest) under: name ].
	ids := subjects at: name ifAbsent: [ ^ self missingSubject: name ].
	aRequest method = #POST ifTrue: [ ^ self find: (self jsonOf: aRequest) in: ids subject: name ].
	path size = 2 ifTrue: [ ^ self json: (1 to: ids size) asArray ].
	^ self version: path third of: ids subject: name
]

{ #category : 'answering' }
AvroFakeRegistry >> error: anErrorCode status: aStatusCode text: aString [

	^ (self json: {
				   ('error_code' -> anErrorCode).
				   ('message' -> aString) } asDictionary)
		  statusLine: (ZnStatusLine code: aStatusCode);
		  yourself
]

{ #category : 'answering' }
AvroFakeRegistry >> find: aDictionary in: ids subject: aString [

	| version |
	version := ids indexOf: (schemas indexOf: aDictionary).
	^ version = 0
		  ifTrue: [ self error: 40403 status: 404 text: 'Schema not found' ]
		  ifFalse: [ self version: version of: ids subject: aString ]
]

{ #category : 'accessing' }
AvroFakeRegistry >> handler: aBlock [

	handler := aBlock
]

{ #category : 'initialization' }
AvroFakeRegistry >> initialize [

	super initialize.
	mutex := Mutex new.
	requests := OrderedCollection new.
	schemas := OrderedCollection new.
	subjects := OrderedDictionary new.
	levels := Dictionary new.
	tellsVersion := true
]

{ #category : 'answering' }
AvroFakeRegistry >> json: aJsonValue [

	^ ZnResponse ok:
		  (ZnEntity with: (AvroJsonWriter print: aJsonValue) type: 'application/vnd.schemaregistry.v1+json;charset=utf-8' asZnMimeType)
]

{ #category : 'answering' }
AvroFakeRegistry >> jsonOf: aRequest [

	| contents |
	contents := aRequest entity contents.
	^ AvroJsonReader parse: (contents isString
			   ifTrue: [ contents ]
			   ifFalse: [ contents utf8Decoded ])
]

{ #category : 'answering' }
AvroFakeRegistry >> levelOf: aSubjectName [

	^ levels at: aSubjectName ifAbsent: [ levels at: '' ifAbsent: [ 'BACKWARD' ] ]
]

{ #category : 'answering' }
AvroFakeRegistry >> missingSubject: aString [

	^ self error: 40401 status: 404 text: ('Subject ''{1}'' not found.' format: { aString })
]

{ #category : 'accessing' }
AvroFakeRegistry >> port [

	^ listener localPort
]

{ #category : 'answering' }
AvroFakeRegistry >> register: aDictionary under: aString [

	| ids id answer |
	ids := subjects at: aString ifAbsent: [ #(  ) ].
	id := schemas indexOf: aDictionary.
	(ids includes: id) ifFalse: [
			id := self add: aDictionary under: aString.
			ids := subjects at: aString ].
	answer := { ('id' -> id) } asDictionary.
	tellsVersion ifTrue: [ answer at: 'version' put: (ids indexOf: id) ].
	^ self json: answer
]

{ #category : 'accessing' }
AvroFakeRegistry >> removeSubject: aString [
	"Delete a subject for ever: its versions begin with 1 again, and the numbers of its schemas are not given again."

	subjects removeKey: aString
]

{ #category : 'serving' }
AvroFakeRegistry >> requestFrom: aStream [
	"Answer nil for what is not HTTP, such as the greeting of TLS. Its random bytes give errors of many classes."

	^ [ ZnRequest readFrom: aStream ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'accessing' }
AvroFakeRegistry >> requestLines [
	"Answer the method and the path of each request, as they were on the network."

	^ self requests collect: [ :each |
			  '{1} {2}' format: {
					  each method.
					  each uri pathQueryFragmentPrintString } ]
]

{ #category : 'accessing' }
AvroFakeRegistry >> requests [

	^ mutex critical: [ requests asArray ]
]

{ #category : 'serving' }
AvroFakeRegistry >> serve: aSocket [
	"The client can leave at any moment."

	| stream |
	stream := ZnNetworkingUtils socketStreamOn: aSocket.
	[
		[
			(self requestFrom: stream) ifNotNil: [ :request |
					mutex critical: [ requests add: request ].
					self write: (self answerFor: request) on: stream ] ]
			on: NetworkError , SocketError
			do: [ :error | "The test has seen it" ] ] ensure: [ stream close ]
]

{ #category : 'starting' }
AvroFakeRegistry >> start [

	listener := Socket newTCP.
	listener listenOn: 0 backlogSize: 50 interface: #[ 127 0 0 1 ].
	process := [ [ self acceptOne ] repeat ] forkAt: Processor userSchedulingPriority + 1 named: 'Fake schema registry'
]

{ #category : 'starting' }
AvroFakeRegistry >> stop [

	process ifNotNil: [ :running | running terminate ].
	listener ifNotNil: [ :socket | socket closeAndDestroy: 0 ].
	process := listener := nil
]

{ #category : 'accessing' }
AvroFakeRegistry >> subjectNamed: aString [
	"Answer the numbers of the schemas of a subject, by version."

	^ subjects at: aString
]

{ #category : 'accessing' }
AvroFakeRegistry >> tellsVersion: aBoolean [
	"Whether the answer to a registration has the version. Karapace leaves it out."

	tellsVersion := aBoolean
]

{ #category : 'accessing' }
AvroFakeRegistry >> url [

	^ 'http://127.0.0.1:{1}' format: { self port }
]

{ #category : 'answering' }
AvroFakeRegistry >> version: aStringOrInteger of: ids subject: aString [

	| version json |
	version := aStringOrInteger = 'latest'
		           ifTrue: [ ids size ]
		           ifFalse: [ aStringOrInteger asInteger ].
	(version between: 1 and: ids size) ifFalse: [
		^ self error: 40402 status: 404 text: ('Version {1} not found.' format: { version }) ].
	json := (schemas at: (ids at: version)) copy.
	json
		at: 'subject' put: aString;
		at: 'version' put: version;
		at: 'id' put: (ids at: version).
	^ self json: json
]

{ #category : 'serving' }
AvroFakeRegistry >> write: anAnswer on: aStream [

	anAnswer isArray
		ifTrue: [ aStream nextPutAll: anAnswer first ]
		ifFalse: [ anAnswer writeOn: aStream ].
	aStream flush
]
