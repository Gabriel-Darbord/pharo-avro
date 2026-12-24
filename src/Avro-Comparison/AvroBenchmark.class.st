"
I measure how long reading and writing take, and how much memory they need.

python/speed.py makes the files that I read, and measures the same with fastavro.

```
(AvroBenchmark on: '/tmp/avro-speed') run.
(AvroBenchmark on: '/tmp/avro-speed') runLargeFileOf: 1024
```

The second line writes and reads a file of 1024 megabytes, and says how much more memory the image has at its largest.
"
Class {
	#name : 'AvroBenchmark',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Avro-Comparison',
	#package : 'Avro-Comparison'
}

{ #category : 'instance creation' }
AvroBenchmark class >> on: aFileReference [

	^ self new
		  setDirectory: aFileReference asFileReference;
		  yourself
]

{ #category : 'private' }
AvroBenchmark >> countIn: aFileReference [

	| count |
	count := 0.
	aFileReference avroRecordsDo: [ :each | count := count + 1 ].
	^ count
]

{ #category : 'private' }
AvroBenchmark >> measure: aString of: aBlock on: aStream [

	| result time |
	Smalltalk garbageCollect.
	time := [ result := aBlock value ] timeToRun.
	aStream
		nextPutAll: ('{1}: {2} ms, {3} records' format: {
						 aString.
						 time asMilliSeconds.
						 result });
		lf
]

{ #category : 'private' }
AvroBenchmark >> memorySize [
	"What the virtual machine has taken from the system for objects, used or not."

	^ Smalltalk vm memorySize
]

{ #category : 'measuring' }
AvroBenchmark >> run [
	"Answer a line for each measure. Writing takes the records from memory, as the script does with fastavro."

	^ String streamContents: [ :out |
			  #( 'null' 'deflate' ) do: [ :codec |
					  | file schema records |
					  file := directory / ('orders-{1}.avro' format: { codec }).
					  self measure: 'Pharo reads ' , codec of: [ self countIn: file ] on: out.
					  file avroReadDo: [ :reader |
							  schema := reader schema.
							  records := reader upToEnd ].
					  self measure: 'Pharo writes ' , codec of: [ self write: records schema: schema codec: codec ] on: out ] ]
]

{ #category : 'measuring' }
AvroBenchmark >> runLargeFileOf: megabytes [
	"The records come one after the other from the small file, so that only the library can keep them."

	| source written size memory most count |
	source := directory / 'orders-null.avro'.
	written := self writtenFile.
	Smalltalk garbageCollect.
	memory := most := self memorySize.
	^ String streamContents: [ :out |
			  self
				  measure: 'Pharo writes the large file'
				  of: [
						  count := 0.
						  source avroReadDo: [ :reader |
								  written avroWrite: reader schema do: [ :writer |
										  [ written size < (megabytes * 1024 * 1024) ] whileTrue: [
												  reader goToStart.
												  reader do: [ :each | writer nextPut: each ].
												  count := count + reader recordCount.
												  most := most max: self memorySize ] ] ].
						  count ]
				  on: out.
			  size := written size.
			  self
				  measure: 'Pharo reads the large file'
				  of: [
						  count := 0.
						  written avroRecordsDo: [ :each |
								  count := count + 1.
								  count \\ 100000 = 0 ifTrue: [ most := most max: self memorySize ] ].
						  count ]
				  on: out.
			  written ensureDelete.
			  out nextPutAll: ('{1} bytes in the file, at most {2} bytes more in memory' format: {
						   size.
						   (most - memory) }) ]
]

{ #category : 'initialization' }
AvroBenchmark >> setDirectory: aFileReference [

	directory := aFileReference
]

{ #category : 'private' }
AvroBenchmark >> write: aCollection schema: aSchema codec: aString [

	self writtenFile avroWrite: aSchema do: [ :writer |
			writer codecName: aString.
			writer nextPutAll: aCollection ].
	^ aCollection size
]

{ #category : 'private' }
AvroBenchmark >> writtenFile [

	^ (directory / 'written.avro')
		  ensureDelete;
		  yourself
]
