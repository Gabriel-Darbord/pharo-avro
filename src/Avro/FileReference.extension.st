Extension { #name : 'FileReference' }

{ #category : '*Avro' }
FileReference >> avroAppendDo: aBlock [
	"Add records at my end. The block has an AvroFileWriter with the schema and the codec that I have."

	| writer |
	writer := AvroFileWriter appendTo: self.
	^ [ aBlock value: writer ] ensure: [ writer close ]
]

{ #category : '*Avro' }
FileReference >> avroReadDo: aBlock [
	"Evaluate the block with an AvroFileReader on me, close me after it, and answer its value."

	^ self binaryReadStreamDo: [ :stream | aBlock value: (AvroFileReader on: stream) ]
]

{ #category : '*Avro' }
FileReference >> avroRecordsDo: aBlock [
	"Evaluate the block with each record. I do not hold the file in memory."

	self avroReadDo: [ :reader | reader do: aBlock ]
]

{ #category : '*Avro' }
FileReference >> avroWrite: aSchema do: aBlock [
	"Make me a new file with records of the schema. The block has an AvroFileWriter, which is closed after it. What I had before is lost."

	| writer |
	self ensureDelete.
	writer := AvroFileWriter on: self binaryWriteStream schema: aSchema.
	^ [ aBlock value: writer ] ensure: [ writer close ]
]
