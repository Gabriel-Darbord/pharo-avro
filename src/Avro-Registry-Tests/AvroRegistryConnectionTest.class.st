"
I test how requests are sent, and what becomes of answers that are damaged, late or missing.
"
Class {
	#name : 'AvroRegistryConnectionTest',
	#superclass : 'AvroRegistryTestCase',
	#category : 'Avro-Registry-Tests-Registry',
	#package : 'Avro-Registry-Tests',
	#tag : 'Registry'
}

{ #category : 'helpers' }
AvroRegistryConnectionTest >> answer: aString [
	"Let the registry answer these characters to everything. A bar stands for the end of a line."

	fake handler: [ :request | { (aString copyReplaceAll: '|' with: String crlf) asByteArray } ]
]

{ #category : 'helpers' }
AvroRegistryConnectionTest >> credentials [

	^ ((self headerAt: 'Authorization') withoutPrefix: 'Basic ') base64Decoded utf8Decoded
]

{ #category : 'helpers' }
AvroRegistryConnectionTest >> headerAt: aString [

	^ fake requests last headers at: aString ifAbsent: [ nil ]
]

{ #category : 'helpers' }
AvroRegistryConnectionTest >> letter [
	"An e with an acute accent, which has one byte in Latin-1 and two in UTF-8."

	^ String with: (Character value: 233)
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testAddressThatIsNone [

	#( 'localhost:8081' 'ftp://localhost' '/subjects' '' ) do: [ :each |
		self should: [ AvroSchemaRegistry on: each ] raise: AvroRegistryError ]
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testAddressWithAPath [

	#( '/api/registry' '/api/registry/' ) do: [ :path |
			self answer: 'HTTP/1.1 200 OK|Content-Length: 2||[]'.
			(AvroSchemaRegistry on: fake url , path) subjects.
			self assert: fake requestLines last equals: 'GET /api/registry/subjects' ]
]

{ #category : 'tests - answers' }
AvroRegistryConnectionTest >> testAnswerInChunks [

	self answer: 'HTTP/1.1 200 OK|Transfer-Encoding: chunked||3|["a|4|","b|2|"]|0||'.
	self assert: (registry subjects collect: [ :each | each name ]) equals: #( 'a' 'b' )
]

{ #category : 'tests - answers' }
AvroRegistryConnectionTest >> testAnswerThatIsCutOff [

	#( '' 'HTTP/1.1 20' 'HTTP/1.1 200 OK|Content-Le' 'HTTP/1.1 200 OK|Content-Length: 100||["a"]'
	   'HTTP/1.1 200 OK|Transfer-Encoding: chunked||3|["a|' ) do: [ :each |
			self answer: each.
			self should: [ registry subjects ] raise: AvroRegistryUnavailableError ]
]

{ #category : 'tests - answers' }
AvroRegistryConnectionTest >> testAnswerThatIsNotJson [

	| error |
	self answer: ('HTTP/1.1 200 OK|Content-Type: text/html|Content-Length: 13||<html>{1}</html' format: { self letter }).
	error := self error: AvroRegistryError from: [ registry subjects ].
	self assert: (error messageText includesSubstring: 'JSON').
	self answer: 'SSH-2.0-OpenSSH_9.6||'.
	error := self error: AvroRegistryError from: [ registry subjects ].
	self assert: (error messageText includesSubstring: 'HTTP')
]

{ #category : 'tests - answers' }
AvroRegistryConnectionTest >> testAnswerUntilTheEndOfTheConnection [

	self answer: 'HTTP/1.1 200 OK||["a"]'.
	self assert: registry subjects size equals: 1
]

{ #category : 'tests - answers' }
AvroRegistryConnectionTest >> testAnswerWithoutWhatItShouldHave [

	#( '{}' '[]' 'null' '3' ) do: [ :each |
			| error |
			self answer: ('HTTP/1.1 200 OK|Content-Length: {1}||{2}' format: {
						 each size.
						 each }).
			error := self error: AvroRegistryError from: [ registry schemaAt: 1 ].
			self assert: (error messageText includesSubstring: 'schema') ]
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testBasicAuthentication [
	"A letter outside of ASCII, a colon, and more than one line of base 64."

	| password |
	password := '{1}:{2}' format: {
			            self letter.
			            (String new: 100 withAll: $x) }.
	registry user: 'ada' password: password.
	registry subjects.
	self assert: self credentials equals: 'ada:' , password
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testErrorOfSomethingElse [
	"A proxy, for example."

	| error |
	self answer: 'HTTP/1.1 401 Unauthorized|Content-Length: 6||<html>'.
	error := self error: AvroRegistryError from: [ registry subjects ].
	self assert: error statusCode equals: 401.
	self assert: error errorCode isNil.
	self assert: (error messageText includesSubstring: 'Unauthorized')
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testErrorOfTheRegistry [

	| error |
	self answer: 'HTTP/1.1 422 Unprocessable Entity|Content-Length: 47||{"error_code":42201,"message":"Invalid schema"}'.
	error := self error: AvroRegistryError from: [ registry subjects ].
	self assert: error class equals: AvroRegistryError.
	self assert: error statusCode equals: 422.
	self assert: error errorCode equals: 42201.
	self assert: (error messageText includesSubstring: 'Invalid schema').
	self assert: (error messageText includesSubstring: 'GET /subjects')
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testFakeRegistryDropsWhatIsNotHttp [
	"The greeting of TLS can have the end of a line in its random bytes. An error in the process of the fake would fail the test that runs."

	| transport |
	transport := H2SocketTransport connectTo: '127.0.0.1' port: fake port within: 5.
	[
		transport send: #[ 22 3 1 200 13 10 200 201 13 10 13 10 ] count: 12 within: 5.
		self assert: (AvroRegistryStream on: transport until: Time millisecondClockValue + 5000) atEnd ] ensure: [ transport closeSoon ].
	self assertEmpty: fake requests
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testHeaderWithTheEndOfALine [

	| error |
	registry token: (String crlf join: #( 'secret' 'X: y' )).
	error := self error: AvroRegistryError from: [ registry subjects ].
	self deny: (error messageText includesSubstring: 'secret').
	self assertEmpty: fake requests
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testHeaders [

	registry headerAt: 'target-sr-cluster' put: 'lsrc-1'.
	registry subjects.
	self assert: (self headerAt: 'Accept') equals: 'application/vnd.schemaregistry.v1+json'.
	self assert: (self headerAt: 'Host') equals: '127.0.0.1:' , fake port asString.
	self assert: (self headerAt: 'Target-Sr-Cluster') equals: 'lsrc-1'.
	self assert: (self headerAt: 'Authorization') isNil
]

{ #category : 'tests - answers' }
AvroRegistryConnectionTest >> testLongAnswer [

	| names |
	names := (1 to: 30000) collect: [ :each | self letter , each asString ].
	fake handler: [ :request | fake json: names ].
	self assert: (registry subjects collect: [ :each | each name ]) equals: names
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testNoAnswerInTime [

	| start error |
	registry timeout: 200 milliSeconds.
	fake handler: [ :request |
			1 second wait.
			nil ].
	start := Time millisecondClockValue.
	error := self error: AvroRegistryUnavailableError from: [ registry subjects ].
	self assert: (Time millisecondsSince: start) < 900.
	self assert: (error messageText includesSubstring: 'time')
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testNoConnection [

	| error |
	fake stop.
	error := self error: AvroRegistryUnavailableError from: [ registry subjects ].
	self assert: (error messageText includesSubstring: '127.0.0.1').
	self assert: error statusCode isNil
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testPasswordInTheAddress [

	registry := AvroSchemaRegistry on: (fake url copyReplaceAll: '//' with: '//ada:s%40cret@').
	registry subjects.
	self assert: self credentials equals: 'ada:s@cret'.
	self deny: (registry printString includesSubstring: 'cret').
	fake stop.
	self deny: ((self error: AvroRegistryError from: [ registry subjects ]) messageText includesSubstring: 'cret')
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testRedirectionIsNotFollowed [

	self answer: 'HTTP/1.1 302 Found|Location: http://127.0.0.1:1/|Content-Length: 0||'.
	self assert: (self error: AvroRegistryError from: [ registry subjects ]) statusCode equals: 302.
	self assert: fake requests size equals: 1
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testRegistryThatCannotWork [

	#( 429 500 503 ) do: [ :code |
			| error |
			self answer: ('HTTP/1.1 {1} No|Content-Length: 0||' format: { code }).
			error := self error: AvroRegistryUnavailableError from: [ registry subjects ].
			self assert: error statusCode equals: code ]
]

{ #category : 'tests - errors' }
AvroRegistryConnectionTest >> testTLSWithAServerThatHasNone [

	registry := AvroSchemaRegistry on: (fake url copyReplaceAll: 'http:' with: 'https:').
	registry timeout: 2 seconds.
	self should: [ registry subjects ] raise: AvroRegistryUnavailableError
]

{ #category : 'tests - options' }
AvroRegistryConnectionTest >> testToken [

	| count |
	registry token: 'abc'.
	registry subjects.
	self assert: (self headerAt: 'Authorization') equals: 'Bearer abc'.
	count := 0.
	registry token: [ 'token' , (count := count + 1) asString ].
	2 timesRepeat: [ registry subjects ].
	self assert: (self headerAt: 'Authorization') equals: 'Bearer token2'
]
