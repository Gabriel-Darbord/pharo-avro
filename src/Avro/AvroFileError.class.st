"
I am signalled when the parts of a file are not as they should be: its header, or the size and the end of a block. A wrong value in a block is an AvroDecodeError.

```
[ AvroFileReader on: #[ 1 2 3 ] readStream ] on: AvroFileError do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroFileError',
	#superclass : 'AvroError',
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}
