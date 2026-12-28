"
I read the files that fastavro packed with snappy, bzip2 and xz, and write the same records for fastavro to read.

python/exchange_files.py makes the files, and reads mine afterwards. The environment variable AVRO_FILES names their directory. Without it my test is skipped.
"
Class {
	#name : 'AvroFileExchangeTest',
	#superclass : 'TestCase',
	#category : 'Avro-Compression-Tests',
	#package : 'Avro-Compression-Tests'
}

{ #category : 'accessing' }
AvroFileExchangeTest >> defaultTimeLimit [

	^ 10 minutes
]

{ #category : 'running' }
AvroFileExchangeTest >> directory [

	^ (OSEnvironment current at: 'AVRO_FILES' ifAbsent: [ self skip: 'AVRO_FILES names no directory' ]) asFileReference
]

{ #category : 'private' }
AvroFileExchangeTest >> exchange: aFileReference codec: aString [

	aFileReference avroReadDo: [ :reader |
			| records |
			self assert: reader codecName equals: aString.
			records := reader upToEnd.
			self assert: records equals: (self recordsNotPackedOf: aFileReference).
			aFileReference parent / ('pharo-' , aFileReference basename) avroWrite: reader schema do: [ :writer |
					writer codecName: aString.
					writer nextPutAll: records ] ]
]

{ #category : 'private' }
AvroFileExchangeTest >> recordsNotPackedOf: aFileReference [
	"The file with the same records whose name begins with null."

	^ aFileReference parent / ('null-' , (aFileReference basename copyAfter: $-)) avroReadDo: [ :reader | reader upToEnd ]
]

{ #category : 'tests' }
AvroFileExchangeTest >> testExchange [

	#( 'snappy' 'bzip2' 'xz' ) do: [ :codec |
			| files |
			files := self directory childrenMatching: ('{1}-*.avro' format: { codec }).
			self denyEmpty: files.
			files do: [ :file | self exchange: file codec: codec ] ]
]
